import 'package:flutter/material.dart';
import '../../../../common/theme/app_theme.dart';
import '../../../../common/widgets/surface_card.dart';
import '../../domain/entity/brand_analysis.dart';

/// Brands that may be behind the scanned page: matches in the brand store (BKB) plus the verdict of
/// the BIR model on the Brand_Discovery server. Hints only, never proof of who owns the website.
class BrandDiscoveryCard extends StatelessWidget {
  const BrandDiscoveryCard({
    super.key,
    required this.data,
    required this.status,
    required this.scannedHost,
    required this.fallback,
    this.logo,
  });

  final BrandDiscoveryResult data;
  final String status;

  /// Host of the address the user scanned; the page may have redirected elsewhere.
  final String scannedHost;

  /// Shown when the lookup failed.
  final String fallback;

  /// Logo of the brand [BrandDiscoveryResult.logoOwner] names.
  final Widget? logo;

  String? get _bir => switch (data.classificationReason) {
    'REMOTE_BUSY' =>
      'Máy chủ Brand Discovery đang bận. Quét lại trang này để thử lần nữa.',
    'REMOTE_NOT_VERIFIED' =>
      'Máy chủ Brand Discovery không nhận diện được trang này',
    'REMOTE_UNAVAILABLE' =>
      'Không kết nối được máy chủ Brand Discovery. Quét lại trang này để thử lần nữa.',
    'REMOTE_RESULT_MISMATCH' || 'REMOTE_PAGE_UNREADABLE' =>
      'Máy chủ Brand Discovery trả về kết quả không dùng được',
    'URL_ONLY' => 'Không chạy vì chưa lấy được nội dung trang',
    'BIR_NOT_CONFIGURED' => 'Máy chủ chưa bật mô hình này',
    'BIR_UNAVAILABLE' || 'BIR_NO_VERDICT' => 'Mô hình không trả về kết quả',
    _ when data.birBrand != null => 'Nhận ra ${data.birBrand}',
    'REMOTE_BIR' when data.bkbStatus == 'NOT_FOUND' =>
      'Không tìm thấy thương hiệu này trong kho',
    'REMOTE_BIR' => 'Chưa đủ căn cứ để kết luận',
    _ => null,
  };

  String get _siteNameLabel => switch (data.siteNameSource) {
    'html:title' => 'Tên trong tiêu đề trang',
    'html:h1' => 'Tên trong tiêu đề chính',
    'jsonld:organization.name' ||
    'jsonld:organization.alternateName' => 'Tên tổ chức do trang khai báo',
    'meta:og:site_name' ||
    'meta:application-name' ||
    'meta:twitter:site' => 'Tên do trang khai báo',
    'remote' => 'Tên do Brand Discovery tra được',
    _ => 'Tên xuất hiện trên trang',
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final note = TextStyle(
      fontSize: 12,
      height: 1.5,
      color: colors.onSurfaceVariant,
    );
    final unavailable = status == 'UNAVAILABLE';
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.storefront_outlined, size: 21, color: colors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Thương hiệu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (unavailable) Text(fallback, style: note) else ..._found(note),
        ],
      ),
    );
  }

  List<Widget> _found(TextStyle note) {
    final shown = data.shown;
    final others = [
      for (final candidate in data.candidates)
        if (candidate != shown) candidate,
    ];
    final siteName = data.siteName;
    final sameName =
        siteName != null && siteName.toLowerCase() == shown?.name.toLowerCase();
    final mismatch = data.candidates.any((item) => item.domainInBkb == false);
    return [
      if (shown != null)
        _Brand(
          name: shown.name,
          logo: data.logoOwner == shown.id ? logo : null,
          match: _Match.of(shown),
        )
      else if (data.birBrand case final name?)
        _Brand(name: name, match: _Match.notStored)
      else
        Text(
          status == 'NEEDS_VERIFICATION'
              ? 'Chưa có trong kho thương hiệu'
              : 'Chưa tìm thấy thương hiệu phù hợp',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      const SizedBox(height: 6),
      if (shown != null && shown.domains.isNotEmpty)
        _Fact('Tên miền trong kho', shown.domains.join(', ')),
      if (shown != null && _evidence(shown).isNotEmpty)
        _Fact('Khớp nhờ', _evidence(shown).join(', ')),
      if (siteName != null && !sameName) _Fact(_siteNameLabel, siteName),
      if (shown == null) ...[
        if (data.industryHint case final industry?)
          _Fact('Lĩnh vực do trang khai báo', industry),
        if (data.descriptionHint case final description?)
          _Fact('Mô tả của website', description),
      ],
      if (_bir case final bir?) _Fact('Mô hình BIR', bir),
      if (data.siteHost case final host? when _bare(host) != _bare(scannedHost))
        _Fact('Tên miền đã đối chiếu', host),
      if (others.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          shape: const Border(),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(
            'Xem thêm ${others.length} thương hiệu có thể liên quan',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          children: [for (final item in others) _OtherBrand(item)],
        ),
      const SizedBox(height: 10),
      Text(
        [
          'Thông tin tham khảo, không tính vào điểm nghi ngờ.',
          if (data.scope == 'URL_ONLY') 'Chỉ đối chiếu địa chỉ web.',
          if (data.truncated) 'Danh sách đã được rút gọn.',
          if (mismatch) 'Danh sách tên miền trong kho có thể chưa đầy đủ.',
          status == 'NEEDS_VERIFICATION' && shown == null
              ? 'Thông tin do website tự khai, chưa xác minh.'
              : 'Chưa xác minh chủ sở hữu website.',
        ].join(' '),
        style: note,
      ),
    ];
  }
}

String _bare(String host) =>
    host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');

List<String> _evidence(BrandCandidate candidate) => [
  if (candidate.matchSources.contains('domain_label')) 'tên trong địa chỉ web',
  if (candidate.matchSources.contains('page_claim')) 'tên trong nội dung trang',
  if (candidate.matchSources.contains('bkb_name')) 'tên hoặc bí danh trong kho',
];

/// How the website's domain compares with the brand store.
enum _Match {
  domain('Tên miền khớp với kho', Icons.check_circle_outline_rounded),
  otherDomain('Tên miền chưa khớp với kho', Icons.info_outline_rounded),
  noDomain('Kho chưa có tên miền để đối chiếu', Icons.help_outline_rounded),
  notStored('Chưa khớp mục nào trong kho', Icons.help_outline_rounded);

  const _Match(this.text, this.icon);
  final String text;
  final IconData icon;

  static _Match of(BrandCandidate candidate) => switch (candidate.domainInBkb) {
    true => domain,
    false => otherDomain,
    null => noDomain,
  };

  Color color(BuildContext context) => switch (this) {
    domain => Theme.of(context).colorScheme.primary,
    otherDomain => AppTheme.tone(context, RiskTone.caution),
    _ => Theme.of(context).colorScheme.onSurfaceVariant,
  };
}

class _Brand extends StatelessWidget {
  const _Brand({required this.name, required this.match, this.logo});
  final String name;
  final _Match match;
  final Widget? logo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (logo != null) ...[
        Container(
          width: 56,
          height: 56,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Colors.white,
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: .5),
            ),
          ),
          child: logo,
        ),
        const SizedBox(width: 14),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            _MatchLine(match),
          ],
        ),
      ),
    ],
  );
}

class _MatchLine extends StatelessWidget {
  const _MatchLine(this.match);
  final _Match match;

  @override
  Widget build(BuildContext context) {
    final color = match.color(context);
    return Row(
      children: [
        Icon(match.icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            match.text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _OtherBrand extends StatelessWidget {
  const _OtherBrand(this.candidate);
  final BrandCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final detail = TextStyle(
      fontSize: 12,
      height: 1.5,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            candidate.name,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          _MatchLine(_Match.of(candidate)),
          if (candidate.domains.isNotEmpty)
            Text(candidate.domains.join(', '), style: detail),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
      ],
    ),
  );
}
