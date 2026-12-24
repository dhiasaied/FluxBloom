import 'package:shared_preferences/shared_preferences.dart';

/// The little persistence the app needs, behind an interface tests can fake.
abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
}

class PreferencesStore implements KeyValueStore {
  PreferencesStore(this._preferences);

  static Future<PreferencesStore> open() async =>
      PreferencesStore(await SharedPreferences.getInstance());

  final SharedPreferences _preferences;

  @override
  String? read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}

class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? values]) : values = values ?? {};

  final Map<String, String> values;

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}
