import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/brand_analysis.dart';
import '../../domain/entity/prediction_result.dart';
import 'brand_discovery_card.dart';

class BrandAnalysisCard extends StatelessWidget {
  const BrandAnalysisCard({super.key, required this.result});
  final PredictionResult result;

  String _title(String status) => switch (status) {
    'OFFICIAL_DOMAIN' => 'Tên miền chính thức',
    'BRAND_IDENTIFIED' => 'Đã nhận diện thương hiệu',
    'UNKNOWN' => 'Chưa xác định được thương hiệu',
    _ => 'Thông tin thương hiệu tạm thời không khả dụng',
  };

  String _explanation(String status) {
    final decision = result.label == PredictionLabel.phishing
        ? 'Phishing'
        : 'BENIGN';
    return switch (status) {
      'OFFICIAL_DOMAIN' =>
        'Dịch vụ tra cứu xác nhận tên miền thuộc thương hiệu. Không có căn cứ kết luận mạo danh thương hiệu qua tên miền. Kết quả $decision của U-PIG được giữ nguyên.',
      'BRAND_IDENTIFIED' || 'SUSPECTED_IMPERSONATION' =>
        'Thông tin thương hiệu do dịch vụ tra cứu cung cấp.',
      'UNKNOWN' =>
        'Dịch vụ chưa xác định được thương hiệu liên quan đến website này.',
      _ =>
        'Không thể hoàn tất tra cứu thương hiệu. Kết quả $decision của U-PIG được giữ nguyên.',
    };
  }

  Future<void> _openSource(BuildContext context, String source) async {
    try {
      final uri = Uri.tryParse(source);
      if (uri != null &&
          ['https', 'http'].contains(uri.scheme) &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Keep the scan visible when no browser is available.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được nguồn xác minh.')),
      );
    }
  }

  Widget _logo(BrandAnalysis? brand) {
    const fallback = Icon(Icons.business_outlined, size: 40);
    if (brand == null || brand.logos.isEmpty) return fallback;
    final logo = brand.logos.first;
    if (logo.dataUri != null) {
      try {
        return Image.memory(
          base64Decode(logo.dataUri!.split(',').last),
          width: 56,
          height: 56,
          fit: BoxFit.contain,
          cacheWidth: 128,
          errorBuilder: (_, _, _) => fallback,
        );
      } catch (_) {
        return fallback;
      }
    }
    // Even saved scans should never fetch a remote logo on display.
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final brand = result.brandAnalysis;
    final status = brand?.status ?? 'UNAVAILABLE';
    final theme = Theme.of(context);
    final unavailable = status == 'UNAVAILABLE';
    if (brand?.discovery case final discovery?) {
      return BrandDiscoveryCard(
        data: discovery,
        status: status,
        scannedHost: Uri.tryParse(result.url)?.host ?? result.url,
        fallback: _explanation('UNAVAILABLE'),
        logo: brand!.logos.isEmpty ? null : _logo(brand),
      );
    }
    // Previously saved scans use the original brand response.
    final nonOfficial = !unavailable && brand?.isOfficialSite == false;
    final officialOpinion =
        !unavailable &&
        brand?.isOfficialSite == true &&
        brand?.domainInOfficialList == false &&
        status != 'OFFICIAL_DOMAIN';
    // No headline saying the domain is not official: the lookup's list of
    // official domains is often incomplete (self-hosted projects, resellers).
    final String? title = officialOpinion
        ? 'Dịch vụ tra cứu cho là chính thức'
        : status == 'SUSPECTED_IMPERSONATION' ||
              (status == 'BRAND_IDENTIFIED' && nonOfficial)
        ? null
        : _title(status);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('THÔNG TIN THƯƠNG HIỆU', style: theme.textTheme.labelLarge),
          const SizedBox(height: 16),
          if (!unavailable && brand?.brandName != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Center(child: _logo(brand)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        brand!.brandName!,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (brand.organization != null) Text(brand.organization!),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (title != null) ...[
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (officialOpinion)
            const Text('Chưa khớp danh sách tên miền chính thức'),
          if (unavailable ||
              status == 'OFFICIAL_DOMAIN' ||
              brand?.reasoning == null)
            Text(_explanation(status), style: const TextStyle(height: 1.5)),
          if (!unavailable) ...[
            const SizedBox(height: 12),
            Text('Tên miền đang kiểm tra', style: theme.textTheme.labelLarge),
            SelectableText(Uri.tryParse(result.url)?.host ?? result.url),
            if (brand?.registeredDomain != null)
              Text('Tên miền đăng ký: ${brand!.registeredDomain}'),
            if (brand?.confidence != null)
              Text(
                'Độ tin cậy: ${switch (brand!.confidence) {
                  'HIGH' => 'Cao',
                  'MEDIUM' => 'Trung bình',
                  'LOW' => 'Thấp',
                  _ => 'Chưa rõ',
                }}',
              ),
            if (brand?.description != null) ...[
              const SizedBox(height: 8),
              Text(brand!.description!),
            ],
            if (brand != null) ...[
              if (brand.aliases.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Tên gọi khác: ${brand.aliases.join(', ')}'),
              ],
              if (brand.officialDomains.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Tên miền chính thức', style: theme.textTheme.labelLarge),
                for (final domain in brand.officialDomains)
                  SelectableText(domain),
              ],
            ],
            if (brand != null && brand.sources.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Xem nguồn xác minh'),
                children: [
                  for (final source in brand.sources)
                    TextButton.icon(
                      onPressed: () => _openSource(context, source),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(source, style: const TextStyle(height: 1.5)),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
