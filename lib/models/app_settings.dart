/// Wrapper for application-wide settings stored as a dynamic map.
///
/// Provides typed getters for common settings keys with safe defaults.
class AppSettings {
  final Map<String, dynamic> _data;

  const AppSettings({Map<String, dynamic>? data}) : _data = data ?? const {};

  /// Create from Firebase document map.
  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(data: Map<String, dynamic>.from(map));
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_data);

  /// Raw data access.
  Map<String, dynamic> get rawData => Map<String, dynamic>.from(_data);

  // ── Common typed getters ────────────────────────────────────────────

  /// Whether the app is in maintenance mode.
  bool get maintenanceMode => _getBool('maintenanceMode');

  /// Maintenance message displayed to users.
  String get maintenanceMessage => _getString('maintenanceMessage');

  /// Minimum allowed app version.
  String get minAppVersion => _getString('minAppVersion');

  /// Whether force update is required.
  bool get forceUpdate => _getBool('forceUpdate');

  /// Default commission rate for network managers.
  double get defaultCommissionRate => _getDouble('defaultCommissionRate');

  /// Contact email for support.
  String get supportEmail => _getString('supportEmail');

  /// Contact phone for support.
  String get supportPhone => _getString('supportPhone');

  /// Telegram support link.
  String get telegramLink => _getString('telegramLink');

  /// WhatsApp support link.
  String get whatsappLink => _getString('whatsappLink');

  /// Whether deposits are enabled.
  bool get depositsEnabled => _getBool('depositsEnabled', defaultValue: true);

  /// Whether Starlink orders are enabled.
  bool get starlinkEnabled => _getBool('starlinkEnabled', defaultValue: true);

  /// Whether SIM card purchases are enabled.
  bool get simCardsEnabled => _getBool('simCardsEnabled', defaultValue: true);

  /// Whether network submissions are enabled.
  bool get networkSubmissionsEnabled =>
      _getBool('networkSubmissionsEnabled', defaultValue: true);

  /// Welcome message for new users.
  String get welcomeMessage => _getString('welcomeMessage');

  /// Announcement banner text.
  String get announcementText => _getString('announcementText');

  /// Whether the announcement is active.
  bool get announcementActive => _getBool('announcementActive');

  // ── Generic accessors ───────────────────────────────────────────────

  /// Get a value by key with an optional default.
  T? get<T>(String key, {T? defaultValue}) {
    final value = _data[key];
    if (value is T) return value;
    return defaultValue;
  }

  String _getString(String key) => _data[key] as String? ?? '';

  bool _getBool(String key, {bool defaultValue = false}) =>
      _data[key] as bool? ?? defaultValue;

  double _getDouble(String key) => (_data[key] as num?)?.toDouble() ?? 0.0;

  int _getInt(String key) => (_data[key] as num?)?.toInt() ?? 0;

  /// Create a copy with merged overrides.
  AppSettings copyWith(Map<String, dynamic> overrides) {
    return AppSettings(data: {..._data, ...overrides});
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings && _mapsEqual(_data, other._data);

  @override
  int get hashCode => _data.length;

  static bool _mapsEqual(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (a[key] != b[key]) return false;
    }
    return true;
  }

  @override
  String toString() => 'AppSettings(keys: ${_data.keys.toList()})';
}
