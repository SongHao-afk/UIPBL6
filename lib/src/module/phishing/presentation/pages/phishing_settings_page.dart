import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../../../core/config/settings_cubit.dart';
import '../../cubit/history_cubit.dart';
import '../widgets/empty_history_view.dart';
import '../widgets/service_status_card.dart';

class PhishingSettingsPage extends StatelessWidget {
  const PhishingSettingsPage({super.key});

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<SettingsCubit, SettingsState>(
    builder: (context, settings) {
      final scheme = Theme.of(context).colorScheme;
      return PageContent(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SectionHeading('Cài đặt'),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.palette_outlined, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Giao diện',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (mode, icon, label) in const [
                          (
                            ThemeMode.system,
                            Icons.brightness_auto_outlined,
                            'Theo máy',
                          ),
                          (ThemeMode.light, Icons.light_mode_outlined, 'Sáng'),
                          (ThemeMode.dark, Icons.dark_mode_outlined, 'Tối'),
                        ])
                          ChoiceChip(
                            avatar: Icon(icon, size: 17),
                            label: Text(label),
                            selected: settings.theme == mode,
                            showCheckmark: false,
                            onSelected: settings.saving
                                ? null
                                : (_) => context.read<SettingsCubit>().setTheme(
                                    mode,
                                  ),
                          ),
                      ],
                    ),
                  ),
                  if (settings.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        settings.error!,
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const ServiceStatusCard(),
            const SizedBox(height: 18),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history_rounded, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Dữ liệu của bạn',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Lưu tối đa 200 kết quả gần nhất trên máy này.',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final history = context.read<HistoryCubit>();
                        if (await confirmClearHistory(context)) {
                          await history.clear();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  history.state.error ?? 'Đã xoá lịch sử quét',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_sweep_outlined),
                      label: const Text('Xoá lịch sử quét'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeading('Về U-PIG'),
                  Text(
                    'U-PIG xét địa chỉ, nội dung và ảnh chụp của trang web để nhận ra trang lừa đảo.',
                    style: TextStyle(height: 1.7),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Địa chỉ bạn quét được gửi tới máy chủ phân tích. Hãy xoá phần riêng tư trong liên kết trước khi quét.',
                    style: TextStyle(fontSize: 12, height: 1.7),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Kết quả do AI đánh giá, không phải bảo đảm an toàn.',
                    style: TextStyle(fontSize: 12, height: 1.7),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'U-PIG  /  0.1.0',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      );
    },
  );
}
