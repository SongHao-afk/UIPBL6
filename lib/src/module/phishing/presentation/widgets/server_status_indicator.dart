import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common/theme/app_theme.dart';
import '../../cubit/server_status_cubit.dart';
import '../../cubit/server_status_state.dart';
import '../../domain/entity/server_status.dart';

class ServerStatusIndicator extends StatelessWidget {
  const ServerStatusIndicator({super.key});
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ServerStatusCubit, ServerStatusState>(
    builder: (context, state) {
      final (text, color) = switch (state.connection) {
        ServerConnection.checking => (
          'Đang kiểm tra máy chủ',
          Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        ServerConnection.offline => (
          'Mất kết nối máy chủ',
          Theme.of(context).colorScheme.error,
        ),
        ServerConnection.unavailable => (
          'Mô hình chưa sẵn sàng',
          AppTheme.tone(context, RiskTone.caution),
        ),
        ServerConnection.ready when state.metadataError != null => (
          'Máy chủ cần kiểm tra',
          AppTheme.tone(context, RiskTone.caution),
        ),
        ServerConnection.ready => (
          'Sẵn sàng quét',
          AppTheme.tone(context, RiskTone.safe),
        ),
      };
      return Tooltip(
        message:
            '$text. ${state.error ?? state.metadataError ?? 'Bấm để kiểm tra lại'}',
        child: ActionChip(
          avatar: Icon(Icons.circle, size: 9, color: color),
          label: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 12),
          ),
          onPressed: state.connection == ServerConnection.checking
              ? null
              : () => context.read<ServerStatusCubit>().refresh(),
          side: BorderSide(color: color.withValues(alpha: .25)),
          backgroundColor: color.withValues(alpha: .07),
        ),
      );
    },
  );
}
