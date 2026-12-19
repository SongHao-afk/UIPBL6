import 'package:flutter/material.dart';

class AnalysisOverview extends StatelessWidget {
  const AnalysisOverview({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'U-PIG xem những gì?',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.auto_awesome_outlined, color: scheme.primary, size: 18),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Mô hình chấm điểm dựa trên cả ba phần của trang.',
          style: TextStyle(
            fontSize: 12,
            height: 1.6,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        const _AnalysisSignal(
          icon: Icons.link_rounded,
          title: 'Địa chỉ',
          detail: 'Tên miền và đường dẫn có bất thường không',
          number: '01',
        ),
        const _AnalysisSignal(
          icon: Icons.code_rounded,
          title: 'Nội dung trang',
          detail: 'Chữ, biểu mẫu và mã nguồn của trang',
          number: '02',
        ),
        const _AnalysisSignal(
          icon: Icons.image_search_rounded,
          title: 'Hình ảnh',
          detail: 'Ảnh chụp trang khi máy chủ mở',
          number: '03',
        ),
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: .045),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.primary.withValues(alpha: .1)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.hub_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Một số trang chặn máy tự động. Khi đó kết quả chỉ dựa vào phần lấy được.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnalysisSignal extends StatelessWidget {
  const _AnalysisSignal({
    required this.icon,
    required this.title,
    required this.detail,
    required this.number,
  });
  final IconData icon;
  final String title, detail, number;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .22),
              ),
            ),
            child: Icon(icon, size: 19, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            number,
            style: TextStyle(
              fontSize: 10,
              color: scheme.outline.withValues(alpha: .6),
            ),
          ),
        ],
      ),
    );
  }
}
