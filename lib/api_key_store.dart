import 'package:shared_preferences/shared_preferences.dart';

class ApiKeyStore {
  static const String _name = 'groq_api_key';

  static Future<String> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_name) ?? '';
  }

  static Future<void> save(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_name, key.trim());
  }
}
