enum ServerConnection { checking, offline, unavailable, ready }

class ServerStatus {
  const ServerStatus({
    required this.modelLoaded,
    required this.browserEnabled,
    this.modelError,
    this.active = 0,
    this.capacity = 0,
    this.explanationEnabled,
  });
  final bool modelLoaded;
  final bool browserEnabled;
  final String? modelError;
  final int active;
  final int capacity;

  /// Whether the server has a RAG service for quotes; null on servers that do not report it.
  final bool? explanationEnabled;
}

class ModelInfo {
  ModelInfo({
    required this.ready,
    this.architecture,
    this.epoch,
    this.device,
    Map<String, double> thresholds = const {},
    List<String> labels = const [],
  }) : thresholds = Map.unmodifiable(thresholds),
       labels = List.unmodifiable(labels);
  final bool ready;
  final String? architecture;
  final int? epoch;
  final String? device;
  final Map<String, double> thresholds;
  final List<String> labels;
}
