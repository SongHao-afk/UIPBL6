import 'package:flutter/material.dart';
import '../../../../common/utils/percent.dart';

/// The model score on a 0-100% bar, with a mark where the model starts to report phishing.
class PhishingProbabilityIndicator extends StatelessWidget {
  const PhishingProbabilityIndicator({
    super.key,
    required this.probability,
    required this.threshold,
    required this.color,
  });
  final double probability, threshold;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Text(
                'Điểm nghi ngờ',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              formatPercent(probability),
              style: TextStyle(
                fontSize: 28,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 20,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 500),
                tween: Tween(begin: 0, end: probability),
                builder: (_, value, _) => LinearProgressIndicator(
                  value: value.clamp(0, 1),
                  color: color,
                  backgroundColor: color.withValues(alpha: .14),
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Align(
                alignment: Alignment(threshold.clamp(0, 1) * 2 - 1, 0),
                child: Container(
                  width: 3,
                  height: 20,
                  decoration: BoxDecoration(
                    color: scheme.onSurface,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Vạch đánh dấu: từ ${formatPercent(threshold)} trở lên là báo lừa đảo.',
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
