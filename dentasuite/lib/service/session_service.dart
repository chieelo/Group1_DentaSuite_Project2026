import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String _key = 'logged_in_user';
  static const String _tabKey = 'last_tab';

  static Future<void> save(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;

    try {
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      await prefs.remove(_key);
      return null;
    }
  }

  static Future<void> saveTab(String label) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tabKey, label);
  }

  static Future<String?> loadTab() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tabKey);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_tabKey);
  }
}
