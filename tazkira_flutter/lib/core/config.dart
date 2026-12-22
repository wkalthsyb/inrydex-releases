import 'api.dart';

/// إعدادات بتيجي من السيرفر (كابتشا / جوجل) — بتتحمّل مع الـ ping
class ServerConfig {
  static String captchaSite = '';
  static String googleClient = '';
  static String siteName = 'تذكرة';

  static bool get captchaOn => captchaSite.trim().isNotEmpty;
  static bool get googleOn => googleClient.trim().isNotEmpty;

  static Future<void> load() async {
    try {
      final r = await Api.instance.get('ping');
      captchaSite = (r['captcha_site'] ?? '').toString().trim();
      googleClient = (r['google_server_client'] ?? '').toString().trim();
      final n = (r['site'] ?? '').toString().trim();
      if (n.isNotEmpty) siteName = n;
    } catch (_) {
      // لو الشبكة وقعت، التطبيق يشتغل من غير كابتشا/جوجل بدل ما يقف
    }
  }
}
