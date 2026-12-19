import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../common/utils/url_validator.dart';
import '../domain/entity/prediction_result.dart';
import '../domain/entity/scan_failure.dart';
import '../domain/entity/scan_history_item.dart';
import '../domain/entity/scan_job.dart';
import '../domain/usecase/scan_usecases.dart';
import '../domain/usecase/history_usecases.dart';
import 'scan_state.dart';

class _Stopped implements Exception {
  const _Stopped();
}

class ScanCubit extends Cubit<ScanState> {
  ScanCubit({
    required StartScanUseCase start,
    required GetScanStatusUseCase status,
    required SaveScanHistoryUseCase save,
    this.pollInterval = const Duration(seconds: 2),
    this.totalTimeout = const Duration(minutes: 10),
  }) : _start = start,
       _status = status,
       _save = save,
       super(const ScanState());
  final StartScanUseCase _start;
  final GetScanStatusUseCase _status;
  final SaveScanHistoryUseCase _save;
  final Duration pollInterval;
  final Duration totalTimeout;
  Completer<void>? _stopped;
  int _generation = 0;
  bool _active(int run) => !isClosed && run == _generation;

  void changeUrl(String url) {
    if (!state.busy) emit(ScanState(url: url));
  }

  void stop() {
    _generation++;
    if (!(_stopped?.isCompleted ?? true)) _stopped!.complete();
    if (!isClosed) emit(ScanState(url: state.url));
  }

  void reset() => stop();
  Future<void> retry() =>
      _scan(resumeId: state.phase == ScanPhase.failure ? state.scanId : null);

  Future<void> submit() => _scan();

  Future<void> _scan({String? resumeId}) async {
    if (isClosed || state.busy) return;
    final run = ++_generation;
    final cancelled = Completer<void>();
    _stopped = cancelled;
    final clock = Stopwatch()..start();
    final type = state.type;
    emit(ScanState(url: state.url, phase: ScanPhase.validating));

    void fail(String message, {bool canResume = false}) {
      if (!_active(run)) return;
      emit(
        ScanState(
          url: state.url,
          phase: ScanPhase.failure,
          scanId: canResume ? state.scanId : null,
          error: message,
        ),
      );
    }

    const timedOut = ScanFailure(
      FailureKind.timeout,
      'Quét quá lâu chưa xong. Máy chủ có thể vẫn đang chạy.',
    );
    Future<T> request<T>(Future<T> Function() send) {
      if (!_active(run)) throw const _Stopped();
      final remaining = totalTimeout - clock.elapsed;
      if (remaining <= Duration.zero) throw timedOut;
      return Future.any<T>([
        send(),
        cancelled.future.then<T>((_) => throw const _Stopped()),
      ]).timeout(remaining, onTimeout: () => throw timedOut);
    }

    // Retry only status reads. A second POST would queue another scan.
    Future<ScanJob> poll(String id, {bool immediately = false}) async {
      var delay = immediately ? Duration.zero : pollInterval;
      for (var attempt = 0; ; attempt++) {
        if (delay > Duration.zero) {
          await request(() => Future<void>.delayed(delay));
        }
        try {
          return await request(() => _status(id));
        } on ScanFailure catch (e) {
          if (!e.transient || attempt >= 3 || clock.elapsed >= totalTimeout) {
            rethrow;
          }
          delay = e.retryAfter ?? pollInterval;
        }
      }
    }

    try {
      final url = UrlValidator.normalize(state.url);
      emit(
        state.copyWith(url: url, phase: ScanPhase.submitting, scanId: resumeId),
      );
      PredictionResult result;
      var job = resumeId == null
          ? await request(() => _start(url))
          : await poll(resumeId, immediately: true);
      while (true) {
        if (!_active(run)) return;
        if (job.status == JobStatus.failed) {
          fail(
            'Máy chủ không quét được trang này${job.error == null ? '' : ' (${job.error})'}.',
          );
          return;
        }
        if (job.status == JobStatus.completed) {
          if (job.result == null) {
            throw const ScanFailure(
              FailureKind.malformed,
              'Lần quét đã xong nhưng không có kết quả.',
            );
          }
          result = job.result!;
          break;
        }
        emit(
          state.copyWith(
            phase: job.status == JobStatus.queued
                ? ScanPhase.queued
                : ScanPhase.running,
            scanId: job.id,
          ),
        );
        job = await poll(job.id);
      }
      if (!_active(run)) return;
      String? notice;
      try {
        await _save(
          ScanHistoryItem(
            id: '${DateTime.now().microsecondsSinceEpoch}-$run',
            result: result,
            type: type,
            date: DateTime.now(),
            scanId: job.id,
          ),
        );
      } catch (_) {
        notice = 'Đã có kết quả nhưng không lưu được vào lịch sử trên máy này.';
      }
      if (_active(run)) {
        emit(
          state.copyWith(
            phase: ScanPhase.success,
            scanId: job.id,
            result: result,
            notice: notice,
          ),
        );
      }
    } on _Stopped {
      /* Only local observation stopped; the server job is unchanged. */
    } on FormatException catch (e) {
      fail(e.message);
    } on ScanFailure catch (e) {
      fail(e.message, canResume: e.transient);
    } catch (_) {
      fail('Không quét được. Thử lại nhé.');
    } finally {
      clock.stop();
    }
  }

  @override
  Future<void> close() {
    _generation++;
    if (!(_stopped?.isCompleted ?? true)) _stopped!.complete();
    return super.close();
  }
}
