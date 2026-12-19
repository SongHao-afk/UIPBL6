import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../common/utils/percent.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/di/injection.dart';
import '../../domain/usecase/scan_usecases.dart';
import '../../domain/entity/prediction_result.dart';
import '../utils/result_verdict.dart';
import '../widgets/prediction_result_card.dart';
import '../widgets/brand_analysis_card.dart';
import '../widgets/captured_screenshot_card.dart';
import '../widgets/explanation_card.dart';
import '../widgets/scan_features_card.dart';
import 'scan_detail_page.dart';

class ScanResultPage extends StatelessWidget {
  const ScanResultPage({
    super.key,
    required this.result,
    required this.type,
    this.notice,
    this.onScan,
    this.screenshotLoader,
    this.explanationLoader,
  });
  final PredictionResult result;
  final ScanType type;
  final String? notice;
  final VoidCallback? onScan;

  /// Fetches the captured screenshot; defaults to the app's API client.
  final ScreenshotLoader? screenshotLoader;

  /// Fetches the Vietnamese explanation; defaults to the app's API client.
  final ExplanationLoader? explanationLoader;

  ScreenshotLoader? get _loader =>
      screenshotLoader ??
      (locator.isRegistered<GetScanScreenshotUseCase>()
          ? locator<GetScanScreenshotUseCase>().call
          : null);
  ExplanationLoader? get _explanationLoader =>
      explanationLoader ??
      (locator.isRegistered<GetScanExplanationUseCase>()
          ? locator<GetScanExplanationUseCase>().call
          : null);
  void _goToScanner(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    onScan?.call();
  }

  Future<void> _copy(BuildContext context) async {
    final verdict = ResultVerdict.of(result);
    final brand = result.brandAnalysis?.discovery?.shown;
    final match = switch (brand?.domainInBkb) {
      true => ' (tên miền khớp với kho)',
      false => ' (tên miền chưa khớp với kho)',
      null => '',
    };
    String message;
    try {
      await Clipboard.setData(
        ClipboardData(
          text:
              'U-PIG: ${verdict.headline}\n'
              'Trang: ${result.url}\n'
              'Nhãn của mô hình: ${result.label.wire}\n'
              'Điểm nghi ngờ: ${formatPercent(result.probability)} (từ ${formatPercent(result.threshold)} trở lên là báo lừa đảo)\n'
              'Dữ liệu đã dùng: ${modeText(result.mode)}\n'
              '${brand == null ? '' : 'Thương hiệu có thể liên quan: ${brand.name}$match\n'}'
              'Đây là đánh giá tự động, không phải bảo đảm an toàn.',
        ),
      );
      message = 'Đã sao chép kết quả';
    } catch (_) {
      message = 'Không sao chép được kết quả.';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    final full = type == ScanType.full;
    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả quét')),
      body: PageContent(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            PredictionResultCard(result: result),
            gap,
            if (notice != null) ...[SurfaceCard(child: Text(notice!)), gap],
            if (full) ...[
              ExplanationCard(
                result: result,
                loader: _explanationLoader,
                maxWait: AppConfig.explanationTimeout,
              ),
              gap,
            ],
            if (result.brandAnalysis != null) ...[
              BrandAnalysisCard(result: result),
              gap,
            ],
            if (full && result.screenshotUrl != null) ...[
              CapturedScreenshotCard(result: result, loader: _loader),
              gap,
            ],
            ScanFeaturesCard(result: result),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _goToScanner(context),
              icon: const Icon(Icons.radar),
              label: const Text('Quét trang khác'),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _copy(context),
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Sao chép'),
                ),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ScanDetailPage(result: result, type: type),
                    ),
                  ),
                  icon: const Icon(Icons.manage_search, size: 18),
                  label: const Text('Thông số quét'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
