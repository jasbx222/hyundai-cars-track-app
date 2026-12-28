typedef Json = Map<String, dynamic>;

/// Short readers for the shapes the API uses.
extension JsonReader on Json {
  String str(String key) => this[key] as String;
  String? strOrNull(String key) => this[key] as String?;
  int integer(String key) => (this[key] as num).toInt();
  int? integerOrNull(String key) => (this[key] as num?)?.toInt();
  double? decimalOrNull(String key) => (this[key] as num?)?.toDouble();
  bool flag(String key) => this[key] as bool? ?? false;

  /// A `…Utc` field. The server may leave out the `Z`, so the value is always read as UTC.
  DateTime utc(String key) => parseUtc(str(key));
  DateTime? utcOrNull(String key) => this[key] == null ? null : utc(key);

  /// A date without a time: a Baghdad business date.
  DateTime date(String key) => DateTime.parse(str(key));
  DateTime? dateOrNull(String key) => this[key] == null ? null : date(key);

  T object<T>(String key, T Function(Json) read) => read(this[key] as Json);
  T? objectOrNull<T>(String key, T Function(Json) read) => this[key] == null ? null : object(key, read);
  List<T> list<T>(String key, T Function(Json) read) => [for (final item in this[key] as List? ?? const []) read(item as Json)];
  List<String> strings(String key) => [...(this[key] as List? ?? const []).cast<String>()];

  /// The API sends enums by name. A name this version of the app does not know becomes [fallback] instead of a crash.
  T enumeration<T extends Enum>(String key, List<T> values, T fallback) => _byName(this[key] as String?, values) ?? fallback;
  T? enumOrNull<T extends Enum>(String key, List<T> values) => _byName(this[key] as String?, values);
}

DateTime parseUtc(String value) {
  final parsed = DateTime.parse(value);
  return parsed.isUtc ? parsed : DateTime.parse('${value}Z');
}

T? _byName<T extends Enum>(String? name, List<T> values) {
  if (name == null) return null;
  for (final value in values) {
    // A Dart keyword such as `return` is written `$return` here.
    if (value.name.replaceFirst(r'$', '').toLowerCase() == name.toLowerCase()) return value;
  }
  return null;
}

/// The name the API expects for a Dart enum value: `pendingApproval` → `PendingApproval`.
extension ApiName on Enum {
  String get apiName {
    final plain = name.replaceFirst(r'$', '');
    return plain[0].toUpperCase() + plain.substring(1);
  }
}
