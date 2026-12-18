/// Small, strict readers for decoded JSON.
///
/// A wrong type throws [FormatException] instead of being silently coerced,
/// so a contract change surfaces as one mapped failure, not a crash later in
/// the UI.
extension JsonReader on Map<String, dynamic> {
  String str(String key) {
    final value = this[key];
    if (value is String) return value;
    throw FormatException('Expected "$key" to be a string.');
  }

  String? strOrNull(String key) {
    final value = this[key];
    return value is String ? value : null;
  }

  int integer(String key) {
    final value = this[key];
    if (value is num) return value.toInt();
    throw FormatException('Expected "$key" to be a number.');
  }

  int? intOrNull(String key) {
    final value = this[key];
    return value is num ? value.toInt() : null;
  }

  bool flag(String key) => this[key] == true;

  /// A boolean that falls back to [fallback] when the key is missing or not a
  /// boolean - for a flag an older API may not send yet.
  bool flagOr(String key, {required bool fallback}) {
    final value = this[key];
    return value is bool ? value : fallback;
  }

  Map<String, dynamic> obj(String key) {
    final value = this[key];
    if (value is Map<String, dynamic>) return value;
    throw FormatException('Expected "$key" to be an object.');
  }

  Map<String, dynamic>? objOrNull(String key) {
    final value = this[key];
    return value is Map<String, dynamic> ? value : null;
  }

  List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) {
    final value = this[key];
    if (value is! List) return const [];
    return value.whereType<Map<String, dynamic>>().map(parse).toList(growable: false);
  }
}
