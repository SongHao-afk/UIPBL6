import 'package:flutter/material.dart';
import '../../../../common/widgets/surface_card.dart';

class ScanErrorView extends StatelessWidget {
  const ScanErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.canResume = false,
  });
  final String message;
  final VoidCallback onRetry;
  final bool canResume;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Không quét được',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(message),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(canResume ? 'Theo dõi tiếp' : 'Thử lại'),
        ),
        const SizedBox(height: 8),
        Text(
          canResume
              ? 'Xem lại đúng lần quét này, không gửi địa chỉ lần nữa.'
              : 'Thử lại sẽ tạo một lần quét mới.',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    ),
  );
}
