import 'package:flutter/material.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../cubit/scan_state.dart';

class ScanningProgressCard extends StatelessWidget {
  const ScanningProgressCard({
    super.key,
    required this.state,
    required this.onStop,
  });
  final ScanState state;
  final VoidCallback onStop;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.radar, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(switch (state.phase) {
                ScanPhase.queued => 'Đang chờ tới lượt',
                ScanPhase.running => 'Đang phân tích trang',
                ScanPhase.validating => 'Đang kiểm tra địa chỉ',
                ScanPhase.submitting when state.scanId != null =>
                  'Đang theo dõi tiếp lần quét',
                _ => 'Đang gửi tới máy chủ',
              }, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const LinearProgressIndicator(),
        const SizedBox(height: 16),
        Text(state.url, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8),
        Text(
          state.phase == ScanPhase.queued
              ? 'Máy chủ quét lần lượt từng trang. Trang này sẽ chạy ngay khi tới lượt.'
              : 'Máy chủ đang mở trang, chụp ảnh, chấm điểm rồi tra thương hiệu. Thường mất dưới một phút.',
          style: const TextStyle(fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: onStop,
          icon: const Icon(Icons.stop_circle_outlined),
          label: const Text('Dừng theo dõi'),
        ),
        const Text(
          'Chỉ dừng trên máy này, máy chủ vẫn quét tiếp.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    ),
  );
}
