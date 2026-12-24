import 'package:flutter/material.dart';
import 'api.dart';
import 'store.dart';
import 'theme.dart';

class ScannerLogin extends StatefulWidget {
  final ScannerApi api;
  final ScannerStore store;
  final VoidCallback onDone;
  const ScannerLogin({super.key, required this.api, required this.store, required this.onDone});

  @override
  State<ScannerLogin> createState() => _ScannerLoginState();
}

class _ScannerLoginState extends State<ScannerLogin> {
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _go() async {
    setState(() { _busy = true; _err = null; });
    try {
      final r = await widget.api.login(_phone.text.trim(), _pass.text);
      if (r['ok'] == true) {
        final t = (r['token'] ?? '').toString();
        await widget.store.setToken(t);
        widget.api.token = t;
        widget.onDone();
      } else {
        setState(() => _err = (r['error'] ?? 'مش عارف أدخل').toString());
      }
    } catch (e) {
      setState(() => _err = 'مفيش اتصال بالسيرفر — اتأكد من النت');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 64, width: 64,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(color: kGold.withValues(alpha: .14), borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.qr_code_scanner_rounded, color: kGold, size: 34),
                ),
                Text('ماسح التذاكر', style: aStyle(24, w: FontWeight.w800), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('دخول فريق التنظيم على البوابة', style: aStyle(14, c: kDim), textAlign: TextAlign.center),
                const SizedBox(height: 26),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الموبايل'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة السر'),
                  onSubmitted: (_) => _go(),
                ),
                if (_err != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: kBad.withValues(alpha: .12), borderRadius: BorderRadius.circular(12), border: Border.all(color: kBad.withValues(alpha: .4))),
                    child: Text(_err!, style: aStyle(13, c: kBad)),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _busy ? null : _go,
                  child: _busy
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF151009)))
                      : const Text('دخول'),
                ),
                const SizedBox(height: 14),
                Text('الحساب بيتم من المنظّم: فريق التنظيم بياخد رقمه وكلمة السر من لوحة المنظّم.',
                    style: aStyle(12, c: kDim), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
