import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// خريطة جوجل المدمجة (بدون API key) — نفس الـ embed اللي الموقع بيستخدمه
class MapEmbed extends StatefulWidget {
  final String url;
  final double height;
  const MapEmbed({super.key, required this.url, this.height = 170});

  @override
  State<MapEmbed> createState() => _MapEmbedState();
}

class _MapEmbedState extends State<MapEmbed> {
  late final WebViewController _c;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loaded = true);
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            WebViewWidget(controller: _c),
            if (!_loaded)
              const ColoredBox(
                color: Color(0xFFF2F2F7),
                child: Center(child: SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))),
              ),
          ],
        ),
      ),
    );
  }
}
