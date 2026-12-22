import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/api.dart';

/// ويدجت Cloudflare Turnstile جوه التطبيق.
/// بيحمّل صفحة صغيرة من السيرفر (/captcha) واللي بتبعت التوكن عن طريق قناة TzNative.
class TurnstileBox extends StatefulWidget {
  final ValueChanged<String> onToken;
  const TurnstileBox({super.key, required this.onToken});

  @override
  State<TurnstileBox> createState() => _TurnstileBoxState();
}

class _TurnstileBoxState extends State<TurnstileBox> {
  WebViewController? _c;
  int _gen = 0;
  String? _token;

  void _boot() {
    final gen = ++_gen;
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..addJavaScriptChannel('TzNative', onMessageReceived: (m) {
        final t = m.message.trim();
        if (t.isEmpty) return;
        if (!mounted || gen != _gen) return;
        setState(() => _token = t);
        widget.onToken(t);
      })
      ..loadRequest(Uri.parse('${ApiConfig.base}/captcha'));
    if (mounted) setState(() => _c = c);
  }

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return const SizedBox(height: 80);
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: const Color(0x00000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: WebViewWidget(controller: c)),
          if (_token != null)
            Positioned(
              right: 0,
              top: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user, size: 16, color: Color(0xFF16A34A)),
                  const SizedBox(width: 4),
                  const Text('اتأكد', style: TextStyle(fontSize: 11, color: Color(0xFF16A34A))),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _token = null;
                        widget.onToken('');
                        _boot();
                      });
                    },
                    child: const Text('تغيير', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
