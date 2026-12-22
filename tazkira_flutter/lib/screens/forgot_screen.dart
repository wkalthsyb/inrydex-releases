import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/config.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/turnstile.dart';

/// استعادة الباسورد: (١) نجيب كود على الإيميل (٢) الكود + باسورد جديد
class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});

  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  int _step = 0;
  bool _busy = false;
  String? _error;
  String _sentTo = '';
  String _cf = '';
  final _id = TextEditingController(); // موبايل أو إيميل
  final _code = TextEditingController();
  final _pass = TextEditingController();

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final v = _id.text.trim();
      final res = await Api.instance.post('forgot', {
        if (v.contains('@')) 'email': v else 'phone': v,
        if (_cf.isNotEmpty) 'cf': _cf,
      });
      setState(() {
        _sentTo = (res['sent_to'] ?? '').toString();
        _step = 1;
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _busy = false;
      });
    }
  }

  Future<void> _reset() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final v = _id.text.trim();
      final res = await Api.instance.post('reset', {
        if (v.contains('@')) 'email': v else 'phone': v,
        'code': _code.text.trim(),
        'pass': _pass.text,
        if (_cf.isNotEmpty) 'cf': _cf,
      });
      await Session.instance.setAuth(res['token'].toString(), (res['user'] as Map).cast<String, dynamic>());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: const Text('نسيت الباسورد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Text(
            _step == 0
                ? 'اكتب رقم موبايلك أو إيميلك وهنبعتلك كود ٦ أرقام.'
                : 'بعتنالك كود على $_sentTo — اكتبه وحط باسورد جديد.',
            style: TextStyle(fontSize: 13, color: c.dim),
          ),
          const SizedBox(height: 16),
          if (_step == 0)
            TextField(
              controller: _id,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'الموبايل أو الإيميل'),
            )
          else ...[
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الكود (٦ أرقام)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'الباسورد الجديد'),
            ),
          ],
          if (ServerConfig.captchaOn) ...[
            const SizedBox(height: 12),
            TurnstileBox(onToken: (t) => setState(() => _cf = t)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : (_step == 0 ? _send : _reset),
            child: _busy
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_step == 0 ? 'ابعت الكود' : 'احفظ الباسورد الجديد'),
          ),
          if (_step == 1)
            TextButton(
              onPressed: _busy ? null : () => setState(() => _step = 0),
              child: const Text('غيّر الموبايل/الإيميل'),
            ),
        ],
      ),
    );
  }
}
