import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../cubit/server_status_cubit.dart';
import '../../cubit/server_status_state.dart';
import '../../domain/entity/server_status.dart';
import 'server_status_indicator.dart';

class ServiceStatusCard extends StatelessWidget {
  const ServiceStatusCard({super.key});

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ServerStatusCubit, ServerStatusState>(
    builder: (context, state) {
      final scheme = Theme.of(context).colorScheme;
      return SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.cloud_done_outlined, color: scheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Máy chủ phân tích',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const ServerStatusIndicator(),
            if (state.health != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  _Detail(
                    icon: Icons.psychology_outlined,
                    text: state.health!.modelLoaded
                        ? 'Đã nạp mô hình'
                        : 'Chưa nạp mô hình',
                  ),
                  _Detail(
                    icon: Icons.web_outlined,
                    text: state.health!.browserEnabled
                        ? 'Chụp được trang'
                        : 'Không chụp được trang',
                  ),
                  _Detail(
                    icon: Icons.layers_outlined,
                    text:
                        'Đang quét ${state.health!.active}/${state.health!.capacity}',
                  ),
                  if (state.health!.explanationEnabled case final enabled?)
                    _Detail(
                      icon: Icons.menu_book_outlined,
                      text: enabled
                          ? 'Giải thích có nguồn dẫn chứng'
                          : 'Giải thích không có nguồn',
                    ),
                ],
              ),
            ],
            if (state.error ?? state.metadataError case final String error)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  error,
                  style: TextStyle(color: scheme.error, height: 1.6),
                ),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: state.connection == ServerConnection.checking
                    ? null
                    : () => context.read<ServerStatusCubit>().refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  state.connection == ServerConnection.checking
                      ? 'Đang kiểm tra…'
                      : 'Kiểm tra kết nối',
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ],
  );
}
