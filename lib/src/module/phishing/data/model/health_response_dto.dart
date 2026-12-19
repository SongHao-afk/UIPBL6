import '../../domain/entity/server_status.dart';
import 'json_reader.dart';

class HealthResponseDto {
  const HealthResponseDto(this._value);
  final ServerStatus _value;
  factory HealthResponseDto.fromJson(Map<String, dynamic> json) {
    JsonReader.string(json['status']);
    final queue = JsonReader.object(json['queue'] ?? <String, dynamic>{});
    return HealthResponseDto(
      ServerStatus(
        modelLoaded: JsonReader.boolean(json['model_loaded']),
        browserEnabled: JsonReader.boolean(json['browser_enabled']),
        modelError: JsonReader.optionalString(json['model_error']),
        active: JsonReader.integer(queue['active'] ?? 0),
        capacity: JsonReader.integer(queue['capacity'] ?? 0),
        explanationEnabled: json['explanation_enabled'] is bool
            ? json['explanation_enabled'] as bool
            : null,
      ),
    );
  }
  ServerStatus toEntity() => _value;
}
