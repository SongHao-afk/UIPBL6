class BrandLogo {
  const BrandLogo({
    this.url,
    this.dataUri,
    this.contentType,
    this.verified = false,
  });
  final String? url;
  final String? dataUri;
  final String? contentType;
  final bool verified;
}

class BrandCandidate {
  const BrandCandidate({
    required this.id,
    required this.name,
    required this.matchSources,
    required this.domains,
    this.domainInBkb,
  });

  final String id;
  final String name;
  final List<String> matchSources;
  final List<String> domains;
  final bool? domainInBkb;
}

class BrandDiscoveryResult {
  const BrandDiscoveryResult({
    this.scope,
    this.siteHost,
    this.siteName,
    this.siteNameSource,
    this.industryHint,
    this.descriptionHint,
    this.precheckStatus,
    this.discoveryStatus,
    this.bkbStatus,
    this.classificationReason,
    this.bkbBrandName,
    this.logoBrandId,
    this.candidates = const [],
    this.truncated = false,
  });

  final String? scope;
  final String? siteHost;
  final String? siteName;
  final String? siteNameSource;
  final String? industryHint;
  final String? descriptionHint;
  final String? precheckStatus;
  final String? discoveryStatus;
  final String? bkbStatus;
  final String? classificationReason;

  /// Brand named by the BIR model, when [bkbStatus] is POSSIBLE_EXISTING.
  final String? bkbBrandName;

  /// Whose logo `BrandAnalysis.logos` holds; null in scans saved before the backend sent it.
  final String? logoBrandId;
  final List<BrandCandidate> candidates;
  final bool truncated;

  /// The candidate to show first, by the backend's rule (`_shown_logo`): the one whose known domains
  /// include the website, else the first.
  BrandCandidate? get shown {
    for (final candidate in candidates) {
      if (candidate.domainInBkb == true) return candidate;
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  /// Older scans only carried a logo when there was a single candidate.
  String? get logoOwner =>
      logoBrandId ?? (candidates.length == 1 ? candidates.single.id : null);

  String? get birBrand =>
      bkbStatus == 'POSSIBLE_EXISTING' ? bkbBrandName : null;
}

class BrandAnalysis {
  const BrandAnalysis({
    required this.status,
    this.discovery,
    this.brandName,
    this.organization,
    this.description,
    this.confidence,
    this.registeredDomain,
    this.isOfficialSite,
    this.domainInOfficialList,
    this.aliases = const [],
    this.officialDomains = const [],
    this.logos = const [],
    this.reasoning,
    this.sources = const [],
  });
  final String status;
  final BrandDiscoveryResult? discovery;
  final String? brandName;
  final String? organization;
  final String? description;
  final String? confidence;
  final String? registeredDomain;
  final bool? isOfficialSite;
  final bool? domainInOfficialList;
  final List<String> aliases;
  final List<String> officialDomains;
  final List<BrandLogo> logos;
  final String? reasoning;
  final List<String> sources;
}
