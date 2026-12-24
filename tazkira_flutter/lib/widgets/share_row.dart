import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';

/// صف المشاركة: نسخ / واتساب / فيسبوك / إنستجرام / تيك توك / مشاركة
class ShareRow extends StatelessWidget {
  final String title;
  final String url;
  final String label;

  const ShareRow({super.key, required this.title, required this.url, this.label = 'شارك الفعالية'});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('الرابط اتنسخ'), duration: Duration(seconds: 2)),
    );
  }

  Future<void> _open(BuildContext context, String link) async {
    try {
      await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادر يفتح التطبيق ده'), duration: Duration(seconds: 2)),
        );
      }
    }
  }

  Future<void> _instagram(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('الرابط اتنسخ — الصقه في الاستوري أو البايو'), duration: Duration(seconds: 3)),
    );
    await _open(context, 'https://www.instagram.com/');
  }

  Future<void> _tiktok(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('الرابط اتنسخ — الصقه في البايو أو التعليق'), duration: Duration(seconds: 3)),
    );
    await _open(context, 'https://www.tiktok.com/');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = '$title\n$url';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, color: c.txt, fontSize: 13.5)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _btn(context, Icons.link, 'نسخ', () => _copy(context)),
              _btn(context, Icons.chat, 'واتساب', () => _open(context, 'https://wa.me/?text=${Uri.encodeComponent(text)}')),
              _btn(context, Icons.facebook, 'فيسبوك', () => _open(context, 'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(url)}')),
              _btn(context, Icons.camera_alt_outlined, 'إنستجرام', () => _instagram(context)),
              _btn(context, Icons.music_note, 'تيك توك', () => _tiktok(context)),
              _btn(context, Icons.share, 'مشاركة', () async {
                try {
                  await Share.share(text);
                } catch (_) {
                  await _copy(context);
                }
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: c.card2,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: c.acc),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.txt)),
          ],
        ),
      ),
    );
  }
}
