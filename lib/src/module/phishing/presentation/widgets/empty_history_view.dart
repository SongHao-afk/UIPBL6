import 'package:flutter/material.dart';

class EmptyHistoryView extends StatelessWidget {
  const EmptyHistoryView({
    super.key,
    required this.onScan,
    this.filtered = false,
  });
  final VoidCallback onScan;
  final bool filtered;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 20),
    child: Column(
      children: [
        Icon(
          filtered ? Icons.search_off_rounded : Icons.travel_explore_rounded,
          size: 60,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 24),
        Text(
          filtered ? 'Không có lần quét nào khớp' : 'Chưa có lần quét nào',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Text(
          filtered
              ? 'Thử địa chỉ khác hoặc đổi bộ lọc.'
              : 'Kết quả quét xong sẽ được lưu ở đây, trên máy này.',
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onScan,
          icon: const Icon(Icons.radar),
          label: Text(filtered ? 'Quét trang mới' : 'Quét trang đầu tiên'),
        ),
      ],
    ),
  );
}

Future<bool> confirmClearHistory(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xoá toàn bộ lịch sử quét?'),
        content: const Text(
          'Mọi địa chỉ và kết quả đã lưu trên máy này sẽ bị xoá, không khôi phục được.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xoá hết'),
          ),
        ],
      ),
    ) ??
    false;
