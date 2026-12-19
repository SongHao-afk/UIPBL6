import 'package:flutter/material.dart';
import '../../../../common/theme/app_theme.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/prediction_result.dart';
import '../utils/result_verdict.dart';
import 'phishing_probability_indicator.dart';

extension RiskToneIcon on RiskTone {
  IconData get icon => switch (this) {
    RiskTone.danger => Icons.gpp_bad_outlined,
    RiskTone.caution => Icons.warning_amber_rounded,
    RiskTone.safe => Icons.verified_user_outlined,
  };
}

class PredictionResultCard extends StatelessWidget {
  const PredictionResultCard({super.key, required this.result});
  final PredictionResult result;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final verdict = ResultVerdict.of(result);
    final color = AppTheme.tone(context, verdict.tone);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(verdict.tone.icon, size: 30, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  result.url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            verdict.headline,
            style: TextStyle(
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(verdict.message, style: const TextStyle(height: 1.5)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          PhishingProbabilityIndicator(
            probability: result.probability,
            threshold: result.threshold,
            color: color,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Nhãn của mô hình',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: color.withValues(alpha: .5)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  result.label.wire,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
