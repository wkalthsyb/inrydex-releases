import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

/// جلسة المستخدم + التفضيلات المحلية
class Session {
  Session._();
  static final Session instance = Session._();

  Map<String, dynamic>? user;
  Map<String, dynamic>? org;
  /// بيتغيّر كل ما حد يدخل/يخرج — عشان الصفحة الرئيسية تعيد بناء التابات
  static final ValueNotifier<int> rev = ValueNotifier<int>(0);
  bool get loggedIn => user != null && Api.instance.token != null;
  bool get isOrg => (user?['role'] ?? '') == 'organizer';
  bool get isAdmin => (user?['role'] ?? '') == 'admin';
  ThemeMode themeMode = ThemeMode.dark;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = prefs.getString('theme') == 'light' ? ThemeMode.light : ThemeMode.dark;
    await Api.instance.loadToken();
    final name = prefs.getString('user_name');
    if (Api.instance.token != null && name != null) {
      user = {
        'name': name,
        'phone': prefs.getString('user_phone') ?? '',
        'email': prefs.getString('user_email') ?? '',
      };
    }
    // نتأكد من التوكن في الخلفية
    if (Api.instance.token != null) {
      try {
        final res = await Api.instance.get('me');
        user = (res['user'] as Map).cast<String, dynamic>();
        org = (res['org'] as Map?)?.cast<String, dynamic>();
        await _persistUser();
        rev.value++;
      } catch (_) {}
    }
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', m == ThemeMode.light ? 'light' : 'dark');
  }

  Future<void> setAuth(String token, Map<String, dynamic> u, {Map<String, dynamic>? o}) async {
    await Api.instance.setToken(token);
    user = u;
    org = o;
    await _persistUser();
    rev.value++;
    try {
      final res = await Api.instance.get('me');
      user = (res['user'] as Map).cast<String, dynamic>();
      org = (res['org'] as Map?)?.cast<String, dynamic>();
      await _persistUser();
      rev.value++;
    } catch (_) {}
  }

  Future<void> _persistUser() async {
    final prefs = await SharedPreferences.getInstance();
    final u = user ?? {};
    await prefs.setString('user_name', (u['name'] ?? '').toString());
    await prefs.setString('user_phone', (u['phone'] ?? '').toString());
    await prefs.setString('user_email', (u['email'] ?? '').toString());
  }

  Future<void> logout() async {
    await Api.instance.setToken(null);
    user = null;
    org = null;
    rev.value++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_name');
    await prefs.remove('user_phone');
    await prefs.remove('user_email');
  }
}
