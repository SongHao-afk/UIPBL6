import 'package:flutter/material.dart';
import '../../../../common/utils/percent.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/prediction_result.dart';
import '../utils/result_verdict.dart';

/// Which parts of the page the model scored, and why a part is missing.
class ScanFeaturesCard extends StatelessWidget {
  const ScanFeaturesCard({super.key, required this.result});
  final PredictionResult result;

  static String _screenshotText(PredictionResult result) {
    if (!result.features.screenshot) {
      return captureReason(result.screenshotStatus);
    }
    final effect = result.screenshotEffect;
    // U-PIG v6: with HTML present the screenshot cap can be 0 (chosen on VAL).
    if (effect?.capLogit == 0) return 'Đã chụp, không tính vào điểm';
    if (effect?.changedLabel == true) {
      final text = result.textProbability;
      return text == null
          ? 'Đã dùng, ảnh chụp làm đổi kết luận'
          : 'Đã dùng, ảnh chụp làm đổi kết luận (không tính ảnh thì ${formatPercent(text)})';
    }
    return 'Đã dùng';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final note = TextStyle(
      fontSize: 12,
      height: 1.5,
      color: scheme.onSurfaceVariant,
    );
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dữ liệu đã phân tích',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          for (final (icon, title, used, detail) in [
            (Icons.link, 'Địa chỉ trang', result.features.url, 'Đã dùng'),
            (
              Icons.code,
              'Nội dung trang',
              result.features.html,
              result.features.html
                  ? 'Đã dùng'
                  : captureReason(result.htmlStatus),
            ),
            (
              Icons.image_outlined,
              'Ảnh chụp trang',
              result.features.screenshot,
              _screenshotText(result),
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 21,
                    color: used ? scheme.primary : scheme.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title),
                        Text(detail, style: note),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    used
                        ? Icons.check_circle_outline
                        : Icons.remove_circle_outline,
                    size: 18,
                    color: used ? scheme.primary : scheme.outline,
                  ),
                ],
              ),
            ),
          if (result.warning != null)
            Text(warningText(result.warning!), style: note),
        ],
      ),
    );
  }
}

/// Raw numbers of the scan, for the technical page.
class AnalysisDetailsCard extends StatelessWidget {
  const AnalysisDetailsCard({
    super.key,
    required this.result,
    required this.type,
  });
  final PredictionResult result;
  final ScanType type;
  @override
  Widget build(BuildContext context) {
    final groups = <(String, List<(String, String)>)>[
      (
        'Kết quả mô hình',
        [
          ('Nhãn', result.label.wire),
          ('Điểm nghi ngờ', _percent(result.probability)),
          ('Ngưỡng báo lừa đảo', _percent(result.threshold)),
          (
            'Dữ liệu dùng để chấm',
            '${modeText(result.mode)} (${result.mode.wire})',
          ),
          if (result.textProbability case final p?)
            (
              result.features.html
                  ? 'Chỉ tính địa chỉ + nội dung'
                  : 'Chỉ tính địa chỉ',
              '${_percent(p)}${result.textThreshold == null ? '' : ' (ngưỡng ${_percent(result.textThreshold!)})'}',
            ),
          if (result.screenshotEffect case final effect?) ...[
            ('Ảnh chụp làm thay đổi', _effectText(effect)),
            (
              'Chỉ nhìn ảnh chụp',
              '${_percent(effect.imageOnlyProbability)} (để tham khảo, không cộng vào điểm)',
            ),
          ],
        ],
      ),
      (
        'Truy cập trang',
        [
          ('Địa chỉ đã quét', result.url),
          if (result.finalUrl != null && result.finalUrl != result.url)
            ('Địa chỉ cuối cùng', result.finalUrl!),
          ('Kiểu quét', type == ScanType.quick ? 'Nhanh' : 'Đầy đủ'),
          ('Mã HTTP', result.httpStatus?.toString() ?? 'Không có'),
          ('Nội dung trang', _capture(result.htmlStatus)),
          ('Ảnh chụp', _capture(result.screenshotStatus)),
          ('Số lần mở trang', '${result.crawlAttempts}'),
          ('Thời gian xử lý', '${_decimal(result.elapsedMs / 1000, 1)} giây'),
          if (result.warning != null)
            ('Cảnh báo từ máy chủ', warningText(result.warning!)),
        ],
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (title, rows)) in groups.indexed) ...[
          if (index > 0) const SizedBox(height: 20),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (final (label, value) in rows) _DetailRow(label, value),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _capture(String status) =>
      status == 'CAPTURED' ? 'Đã lấy được' : captureReason(status);

  static String _decimal(double value, int digits) =>
      value.toStringAsFixed(digits).replaceAll('.', ',');

  static String _percent(double p) => '${_decimal(p * 100, 2)}%';

  static String _effectText(ScreenshotEffect effect) {
    if (effect.capLogit == 0) {
      return 'Không: khi đã có nội dung trang thì ảnh chụp không đổi được kết luận (giới hạn 0)';
    }
    final sign = effect.adjustmentLogit >= 0 ? '+' : '';
    return '$sign${_decimal(effect.adjustmentLogit, 2)} logit '
        '(giới hạn ±${_decimal(effect.capLogit, 1)}), '
        '${effect.changedLabel ? 'làm đổi nhãn' : 'không đổi nhãn'}';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final name = Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        );
        final text = SelectableText(
          value,
          style: const TextStyle(fontSize: 14, height: 1.4),
        );
        return constraints.maxWidth < 420
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [name, const SizedBox(height: 3), text],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 200, child: name),
                  Expanded(child: text),
                ],
              );
      },
    ),
  );
}
