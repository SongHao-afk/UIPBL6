import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/entity/server_status.dart';
import '../domain/entity/scan_failure.dart';
import '../domain/usecase/scan_usecases.dart';
import 'server_status_state.dart';

class ServerStatusCubit extends Cubit<ServerStatusState> {
  ServerStatusCubit(this._health, this._model)
    : super(const ServerStatusState());
  final CheckServerHealthUseCase _health;
  final GetModelInfoUseCase _model;
  int _revision = 0;
  Future<void> refresh() async {
    final revision = ++_revision;
    emit(const ServerStatusState());
    try {
      final health = await _health();
      if (isClosed || revision != _revision) return;
      final connection = health.modelLoaded
          ? ServerConnection.ready
          : ServerConnection.unavailable;
      emit(ServerStatusState(connection: connection, health: health));
      if (health.modelLoaded) {
        try {
          final model = await _model();
          if (!isClosed && revision == _revision) {
            emit(
              ServerStatusState(
                connection: model.ready
                    ? connection
                    : ServerConnection.unavailable,
                health: health,
                model: model,
              ),
            );
          }
        } catch (e) {
          if (!isClosed && revision == _revision) {
            emit(
              ServerStatusState(
                connection: connection,
                health: health,
                metadataError: e is ScanFailure
                    ? e.message
                    : 'Không lấy được thông tin mô hình.',
              ),
            );
          }
        }
      }
    } catch (e) {
      if (!isClosed && revision == _revision) {
        emit(
          ServerStatusState(
            connection: ServerConnection.offline,
            error: e is ScanFailure ? e.message : 'Không kết nối được máy chủ.',
          ),
        );
      }
    }
  }
}
