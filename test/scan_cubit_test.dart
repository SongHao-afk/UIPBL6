import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_pbl6/src/module/phishing/cubit/scan_cubit.dart';
import 'package:flutter_pbl6/src/module/phishing/cubit/scan_state.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/prediction_response_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/data/model/scan_job_dto.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/prediction_result.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_failure.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_explanation.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_history_item.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/scan_job.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/entity/server_status.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/repository/phishing_repository.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/repository/scan_history_repository.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/usecase/scan_usecases.dart';
import 'package:flutter_pbl6/src/module/phishing/domain/usecase/history_usecases.dart';
import 'fixtures.dart';

class TestApi implements PhishingRepository {
  Object? failure;
  Object? postFailure;
  Completer<PredictionResult>? pending;
  String? lastPolledId;
  int posts = 0, polls = 0, quickCalls = 0;
  List<String> statuses = ['running', 'completed'];
  @override
  Future<PredictionResult> predict(String url) async {
    quickCalls++;
    posts++;
    if (failure != null) throw failure!;
    return pending == null
        ? PredictionResponseDto.fromJson(predictionJson()).toEntity()
        : pending!.future;
  }

  @override
  Future<ScanJob> start(String url) async {
    posts++;
    if (postFailure != null) throw postFailure!;
    if (pending != null) await pending!.future;
    return ScanJobDto.fromJson(jobJson('queued')).toEntity();
  }

  @override
  Future<ScanJob> status(String id) async {
    lastPolledId = id;
    polls++;
    if (failure != null) throw failure!;
    return ScanJobDto.fromJson(
      jobJson(statuses.length > 1 ? statuses.removeAt(0) : statuses.single),
    ).toEntity();
  }

  Uint8List? shot;
  @override
  Future<Uint8List> screenshot(String path) async =>
      shot ?? (throw StateError('No screenshot'));

  @override
  Future<ScanExplanation> explanation(String path) async =>
      throw StateError('No explanation');

  @override
  Future<ServerStatus> health() async =>
      const ServerStatus(modelLoaded: true, browserEnabled: true);
  @override
  Future<ModelInfo> model() async => ModelInfo(ready: true);
}

class TestHistory implements ScanHistoryRepository {
  final items = <ScanHistoryItem>[];
  bool fail = false;
  @override
  Future<List<ScanHistoryItem>> load() async => List.of(items);
  @override
  Future<void> save(ScanHistoryItem item) async {
    if (fail) throw Exception('storage');
    items.add(item);
  }

  @override
  Future<void> delete(String id) async => items.removeWhere((e) => e.id == id);
  @override
  Future<void> clear() async => items.clear();
}

ScanCubit makeScan(
  TestApi api,
  TestHistory history, {
  Duration timeout = const Duration(seconds: 1),
}) => ScanCubit(
  start: StartScanUseCase(api),
  status: GetScanStatusUseCase(api),
  save: SaveScanHistoryUseCase(history),
  pollInterval: const Duration(milliseconds: 1),
  totalTimeout: timeout,
);
void main() {
  late TestApi api;
  late TestHistory history;
  late ScanCubit cubit;
  setUp(() {
    api = TestApi();
    history = TestHistory();
    cubit = makeScan(api, history);
    cubit.changeUrl('example.com');
  });
  tearDown(() => cubit.close());
  test(
    'new scans always start full jobs and never call quick prediction',
    () async {
      await cubit.submit();
      expect(cubit.state.phase, ScanPhase.success);
      expect(history.items.single.result.probability, .12);
      expect(api.posts, 1);
      expect(api.polls, greaterThan(0));
      expect(history.items.single.type, ScanType.full);
      expect(api.quickCalls, 0);
    },
  );
  test('full scan submission failure creates no history', () async {
    api.postFailure = const ScanFailure(
      FailureKind.authentication,
      'Invalid API key',
    );
    await cubit.submit();
    expect(cubit.state.phase, ScanPhase.failure);
    expect(cubit.state.error, 'Invalid API key');
    expect(history.items, isEmpty);
  });
  test(
    'full scan is queued then running then completed; preserves requested type',
    () async {
      final phases = <ScanPhase>[];
      final sub = cubit.stream.listen((s) => phases.add(s.phase));

      await cubit.submit();
      await Future<void>.delayed(Duration.zero);
      expect(
        phases,
        containsAllInOrder([
          ScanPhase.queued,
          ScanPhase.running,
          ScanPhase.success,
        ]),
      );
      expect(api.posts, 1);
      expect(api.polls, 2);
      expect(history.items.single.type, ScanType.full);
      expect(history.items.single.result.mode, AnalysisMode.url);
      await sub.cancel();
    },
  );
  test('duplicate taps do not create extra POST requests', () async {
    api.pending = Completer();
    final first = cubit.submit();
    await cubit.submit();
    expect(api.posts, 1);
    api.pending!.complete(
      PredictionResponseDto.fromJson(predictionJson()).toEntity(),
    );
    await first;
  });
  test('cancel discards late response and never writes history', () async {
    api.pending = Completer();
    final future = cubit.submit();
    cubit.stop();
    api.pending!.complete(
      PredictionResponseDto.fromJson(predictionJson()).toEntity(),
    );
    await future;
    expect(cubit.state.phase, ScanPhase.initial);
    expect(history.items, isEmpty);
  });
  test('polling timeout and bounded retries create no result', () async {
    api.failure = const ScanFailure(FailureKind.network, 'Offline');

    await cubit.submit();
    expect(cubit.state.phase, ScanPhase.failure);
    expect(api.polls, 4);
    expect(history.items, isEmpty);
    await cubit.close();
    cubit = makeScan(api, history, timeout: const Duration(milliseconds: 8));
    api.failure = null;
    api.statuses = ['running'];
    cubit.changeUrl('example.com');

    await cubit.submit();
    expect(cubit.state.phase, ScanPhase.failure);
    expect(cubit.state.error, contains('quá lâu'));
  });
  test(
    'retry after polling timeouts follows the same scan without another POST',
    () async {
      api.failure = const ScanFailure(FailureKind.timeout, 'Request timed out');
      await cubit.submit();
      expect(cubit.state.phase, ScanPhase.failure);
      expect(cubit.state.scanId, jobJson('queued')['scan_id']);
      expect(api.polls, 4);
      api.failure = null;
      api.statuses = ['completed'];
      await cubit.retry();
      expect(cubit.state.phase, ScanPhase.success);
      expect(api.posts, 1);
      expect(api.lastPolledId, jobJson('queued')['scan_id']);
      expect(history.items.single.scanId, api.lastPolledId);
    },
  );

  test('retry after a terminal failure starts a new scan', () async {
    api.statuses = ['failed'];
    await cubit.submit();
    expect(cubit.state.scanId, isNull);
    api.statuses = ['completed'];
    await cubit.retry();
    expect(api.posts, 2);
    expect(history.items, hasLength(1));
  });

  test('stop during polling prevents additional GET requests', () async {
    api.statuses = ['running'];

    final pending = cubit.submit();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    cubit.stop();
    final count = api.polls;
    await pending;
    expect(api.polls, count);
    expect(history.items, isEmpty);
  });
  test('valid prediction survives history storage failure', () async {
    history.fail = true;
    await cubit.submit();
    expect(cubit.state.phase, ScanPhase.success);
    expect(cubit.state.notice, contains('lịch sử'));
  });
  test('failed job exposes backend error; no history', () async {
    api.statuses = ['failed'];

    await cubit.submit();
    expect(cubit.state.error, contains('Crawler failed'));
    expect(history.items, isEmpty);
  });
  test('invalid URL never calls API', () async {
    cubit.changeUrl('ftp://a.com');
    await cubit.submit();
    expect(api.posts, 0);
    expect(cubit.state.phase, ScanPhase.failure);
  });
  test('closing during pending scan emits no late state', () async {
    api.pending = Completer();
    final pending = cubit.submit();
    await cubit.close();
    api.pending!.complete(
      PredictionResponseDto.fromJson(predictionJson()).toEntity(),
    );
    await pending;
    expect(history.items, isEmpty);
  });
}
