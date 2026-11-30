// Safe readers for JSON maps coming from the network. They never throw:
// a missing or wrongly-typed value becomes an empty/zero default.

String asString(Object? v) => v is String ? v : '';

int asInt(Object? v, {int fallback = 0}) => v is num ? v.toInt() : fallback;

bool asBool(Object? v) => v == true;

List<String> asStringList(Object? v) =>
    v is List ? v.whereType<String>().where((s) => s.trim().isNotEmpty).toList() : <String>[];

List<Map<String, dynamic>> asMapList(Object? v) => v is List
    ? v.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
    : <Map<String, dynamic>>[];
