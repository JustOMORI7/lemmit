typedef JsonMap = Map<String, dynamic>;

/// Tolerant JSON helpers.
///
/// Lemmy instances can run different patch versions and some fields are
/// nullable or omitted. Models should never crash because of a missing field.
JsonMap jsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return const <String, dynamic>{};
}

List<JsonMap> jsonMapList(Object? value) {
  if (value is! List) return const <JsonMap>[];
  return value.map(jsonMap).where((map) => map.isNotEmpty).toList();
}

String? jsonString(Object? value) {
  if (value is String) return value;
  if (value is num || value is bool) return '$value';
  return null;
}

String jsonStringOr(Object? value, String fallback) =>
    jsonString(value) ?? fallback;

int jsonInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? jsonIntOrNull(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

bool jsonBool(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
  }
  return fallback;
}

DateTime? jsonDate(Object? value) {
  final raw = jsonString(value);
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

DateTime jsonDateOr(Object? value, DateTime fallback) =>
    jsonDate(value) ?? fallback;
