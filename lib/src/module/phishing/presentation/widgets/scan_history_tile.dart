import 'package:flutter/material.dart';
import '../../../../common/theme/app_theme.dart';
import '../../../../common/utils/percent.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/scan_history_item.dart';
import '../../domain/entity/prediction_result.dart';
import '../utils/result_verdict.dart';
import 'prediction_result_card.dart' show RiskToneIcon;

class ScanHistoryTile extends StatelessWidget {
  const ScanHistoryTile({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onDelete,
  });
  final ScanHistoryItem item;
  final VoidCallback onOpen, onDelete;
  @override
  Widget build(BuildContext context) {
    final verdict = ResultVerdict.of(item.result);
    final color = AppTheme.tone(context, verdict.tone);
    final date = item.date.toLocal();
    final stamp =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onOpen,
        child: SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(verdict.tone.icon, color: color, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.url,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 5,
                      children: [
                        Text(
                          verdict.shortLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        Text(
                          formatPercent(item.result.probability),
                          style: const TextStyle(fontSize: 12),
                        ),
                        if (item.type == ScanType.quick)
                          const Text(
                            'Quét nhanh',
                            style: TextStyle(fontSize: 12),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stamp,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Xoá lần quét',
                icon: const Icon(Icons.delete_outline, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
