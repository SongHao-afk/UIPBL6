import '../../domain/entity/brand_analysis.dart';

class BrandAnalysisDto {
  static String? _text(Object? value, [int limit = 2000]) {
    if (value is! String || value.trim().isEmpty) return null;
    final text = value.trim();
    return text.length > limit ? text.substring(0, limit) : text;
  }

  static List<String> _strings(Object? value) => value is List
      ? value.take(20).map((e) => _text(e)).whereType<String>().toList()
      : const [];

  static String? safeLink(Object? value) {
    final text = _text(value, 2048);
    final uri = text == null ? null : Uri.tryParse(text);
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  }

  static BrandDiscoveryResult? _discovery(Map value) {
    if (value['provider'] != 'brand_discovery') return null;
    final rows = value['candidates'];
    final candidates = <BrandCandidate>[];
    if (rows is List) {
      for (final row in rows.take(5).whereType<Map>()) {
        final id = _text(row['brand_id'], 100);
        final name = _text(row['name'], 200);
        if (id == null || name == null) continue;
        final match = row['domain_in_bkb'];
        candidates.add(
          BrandCandidate(
            id: id,
            name: name,
            domains: _strings(row['domains']).take(5).toList(),
            matchSources: _strings(row['match_sources']),
            domainInBkb: match is bool ? match : null,
          ),
        );
      }
    }
    final bkb = value['bkb'];
    final profile = value['candidate_profile'];
    return BrandDiscoveryResult(
      scope: _text(value['scope'], 20),
      siteHost: _text(value['site_host'], 253),
      siteName: _text(value['site_name'], 160),
      siteNameSource: _text(value['site_name_source'], 64),
      industryHint: profile is Map
          ? _text(profile['industry_hint'], 160)
          : null,
      descriptionHint: profile is Map
          ? _text(profile['description_hint'], 600)
          : null,
      precheckStatus: _text(value['precheck_status'], 40),
      discoveryStatus: _text(value['discovery_status'], 80),
      bkbStatus: bkb is Map ? _text(bkb['status'], 40) : null,
      classificationReason: bkb is Map
          ? _text(bkb['classification_reason'], 80)
          : null,
      bkbBrandName: bkb is Map ? _text(bkb['brand_name'], 200) : null,
      logoBrandId: _text(value['logo_brand_id'], 100),
      candidates: candidates,
      truncated:
          value['candidates_truncated'] == true ||
          (rows is List && rows.length > 5),
    );
  }

  static List<BrandLogo> _logos(
    Object? rawLogos, {
    bool embeddedOnly = false,
  }) => rawLogos is List
      ? rawLogos
            .take(embeddedOnly ? 1 : 3)
            .whereType<Map>()
            .map((logo) {
              final data = logo['data_uri'];
              final safeData =
                  data is String &&
                  data.length <= 175000 &&
                  RegExp(
                    r'^data:image/(png|jpeg|webp|gif);base64,[A-Za-z0-9+/=]+$',
                  ).hasMatch(data);
              return BrandLogo(
                url: embeddedOnly ? null : safeLink(logo['url']),
                dataUri: safeData ? data : null,
                contentType: _text(logo['content_type'], 40),
                verified: !embeddedOnly && logo['verified'] == true,
              );
            })
            .where((logo) => logo.url != null || logo.dataUri != null)
            .toList()
      : const [];

  static BrandAnalysis? parse(Object? value) {
    if (value is! Map) return null;
    final status = _text(value['status'], 40);
    final discovery = _discovery(value);
    if (discovery != null) {
      const statuses = {
        'POSSIBLE_EXISTING',
        'NEEDS_VERIFICATION',
        'NOT_FOUND',
        'UNAVAILABLE',
      };
      return BrandAnalysis(
        status: statuses.contains(status) ? status! : 'UNAVAILABLE',
        discovery: discovery,
        brandName: _text(value['brand_name'], 200),
        registeredDomain: _text(value['registered_domain'], 253),
        logos: _logos(value['logos'], embeddedOnly: true),
      );
    }
    // Legacy scans in local history have a different, provider-less payload.
    const statuses = {
      'SUSPECTED_IMPERSONATION',
      'OFFICIAL_DOMAIN',
      'BRAND_IDENTIFIED',
      'UNKNOWN',
      'UNAVAILABLE',
    };
    return BrandAnalysis(
      status: statuses.contains(status) ? status! : 'UNKNOWN',
      brandName: _text(value['brand_name'], 200),
      organization: _text(value['organization'], 300),
      description: _text(value['description']),
      confidence: _text(value['confidence'], 30),
      registeredDomain: _text(value['registered_domain'], 253),
      isOfficialSite: value['is_official_site'] is bool
          ? value['is_official_site'] as bool
          : null,
      domainInOfficialList: value['domain_in_official_list'] is bool
          ? value['domain_in_official_list'] as bool
          : null,
      aliases: _strings(value['aliases']),
      officialDomains: _strings(value['official_domains']),
      logos: _logos(value['logos']),
      reasoning: _text(value['reasoning']),
      sources: _strings(
        value['sources'],
      ).map(safeLink).whereType<String>().toList(),
    );
  }

  static Map<String, dynamic>? toJson(BrandAnalysis? value) => value == null
      ? null
      : {
          'status': value.status,
          if (value.discovery case final discovery?) ...{
            'provider': 'brand_discovery',
            'scope': discovery.scope,
            'site_host': discovery.siteHost,
            'site_name': discovery.siteName,
            'site_name_source': discovery.siteNameSource,
            'identity_verified': false,
            if (discovery.industryHint != null ||
                discovery.descriptionHint != null)
              'candidate_profile': {
                'industry_hint': discovery.industryHint,
                'description_hint': discovery.descriptionHint,
              },
            'precheck_status': discovery.precheckStatus,
            'discovery_status': discovery.discoveryStatus,
            'bkb': {
              'status': discovery.bkbStatus,
              'classification_reason': discovery.classificationReason,
              'brand_name': discovery.bkbBrandName,
            },
            'logo_brand_id': discovery.logoBrandId,
            'candidates_truncated': discovery.truncated,
            'candidates': [
              for (final candidate in discovery.candidates)
                {
                  'brand_id': candidate.id,
                  'name': candidate.name,
                  'domains': candidate.domains,
                  'match_sources': candidate.matchSources,
                  'domain_in_bkb': candidate.domainInBkb,
                },
            ],
          },
          'brand_name': value.brandName,
          if (value.discovery == null) ...{
            'organization': value.organization,
            'description': value.description,
            'confidence': value.confidence,
            'is_official_site': value.isOfficialSite,
            'domain_in_official_list': value.domainInOfficialList,
            'aliases': value.aliases,
            'official_domains': value.officialDomains,
            'reasoning': value.reasoning,
            'sources': value.sources,
          },
          'registered_domain': value.registeredDomain,
          'logos': value.logos
              .map(
                (logo) => {
                  'url': logo.url,
                  'data_uri': logo.dataUri,
                  'content_type': logo.contentType,
                  'verified': logo.verified,
                },
              )
              .toList(),
        };
}
