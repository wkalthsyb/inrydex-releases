import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/api.dart';
import '../core/config.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/turnstile.dart';
import 'forgot_screen.dart';

/// أول حرفين من الاسم كأفاتار — «إدارة المنصة» → «إم»
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.trim().isNotEmpty).toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) {
    final ch = parts.first.characters;
    if (ch.length >= 2) return ch.take(2).toString();
    return ch.first;
  }
  return parts[0].characters.first + parts[1].characters.first;
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _register = false;
  String _role = 'attendee';
  bool _busy = false;
  bool _googleBusy = false;
  String? _error;
  String _cf = '';
  String _version = '';
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((pi) {
      if (mounted) setState(() => _version = 'الإصدار ${pi.version} (${pi.buildNumber})');
    });
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await Api.instance.post(
        _register ? 'register' : 'login',
        _register
            ? {
                'name': _name.text.trim(),
                'phone': _phone.text.trim(),
                'email': _email.text.trim(),
                'pass': _pass.text,
                'role': _role,
                if (_cf.isNotEmpty) 'cf': _cf,
              }
            : {
                'phone': _phone.text.trim(),
                'pass': _pass.text,
                if (_cf.isNotEmpty) 'cf': _cf,
              },
      );
      await Session.instance.setAuth(res['token'].toString(), (res['user'] as Map).cast<String, dynamic>());
      if (mounted) setState(() => _busy = false);
    } catch (e) {
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _google() async {
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    try {
      final g = GoogleSignIn(serverClientId: ServerConfig.googleClient, scopes: const ['email', 'profile']);
      final acc = await g.signIn();
      if (acc == null) {
        setState(() => _googleBusy = false);
        return;
      }
      final auth = await acc.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw 'مقدرناش نجيب توكن جوجل — جرّب تاني';
      }
      final res = await Api.instance.post('google', {
        'id_token': idToken,
        if (_cf.isNotEmpty) 'cf': _cf,
      });
      await Session.instance.setAuth(res['token'].toString(), (res['user'] as Map).cast<String, dynamic>());
      if (mounted) setState(() => _googleBusy = false);
    } catch (e) {
      setState(() {
        _googleBusy = false;
        _error = e.toString();
      });
    }
  }

  Widget _roleChip(String label, String value, IconData icon, dynamic c) {
    final on = _role == value;
    return InkWell(
      onTap: () => setState(() => _role = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: on ? c.acc.withOpacity(0.12) : c.card2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? c.acc : c.line, width: on ? 1.5 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: on ? c.acc : c.dim),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: on ? FontWeight.w800 : FontWeight.w500,
                    color: on ? c.acc : c.dim)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final u = Session.instance.user;
    if (u != null) {
      final nm = (u['name'] ?? '').toString().trim();
      final ini = initialsOf(nm);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('حسابي', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: c.acc,
                  child: ini.isEmpty
                      ? Icon(Icons.person, color: c.accTxt, size: 26)
                      : Text(
                          ini,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            color: c.accTxt,
                            fontWeight: FontWeight.w800,
                            fontSize: ini.characters.length > 1 ? 18 : 22,
                            height: 1.1,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nm.isEmpty ? 'بدون اسم' : nm,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text((u['phone'] ?? '').toString(), style: TextStyle(fontSize: 12.5, color: c.dim)),
                      if ((u['email'] ?? '').toString().isNotEmpty)
                        Text((u['email']).toString(), style: TextStyle(fontSize: 12, color: c.dim2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              await Session.instance.logout();
              setState(() {});
            },
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('خروج'),
          ),
          const SizedBox(height: 18),
          if (_version.isNotEmpty)
            Center(child: Text(_version, style: TextStyle(fontSize: 11.5, color: c.dim2))),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Text(_register ? 'حساب جديد' : 'تسجيل الدخول',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('حساب واحد للتذاكر — تقدر تحجز من غيره كضيف كمان',
            style: TextStyle(fontSize: 12, color: c.dim)),
        const SizedBox(height: 16),
        if (_register) ...[
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم بالكامل')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _roleChip('مشتري', 'attendee', Icons.confirmation_number_outlined, c)),
              const SizedBox(width: 8),
              Expanded(child: _roleChip('منظّم فعاليات', 'organizer', Icons.dashboard_outlined, c)),
            ],
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'رقم الموبايل'),
        ),
        const SizedBox(height: 10),
        if (_register) ...[
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'البريد الإلكتروني (اختياري)'),
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          controller: _pass,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'الباسورد'),
        ),
        if (ServerConfig.captchaOn) ...[
          const SizedBox(height: 10),
          TurnstileBox(onToken: (t) => setState(() => _cf = t)),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_register ? 'افتح الحساب' : 'دخول'),
        ),
        if (ServerConfig.googleOn) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _googleBusy ? null : _google,
            icon: _googleBusy
                ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.g_mobiledata, size: 26),
            label: const Text('الدخول بحساب جوجل'),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: () async {
                final ok = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const ForgotScreen()),
                );
                if (ok == true && mounted) setState(() {});
              },
              child: const Text('نسيت الباسورد؟'),
            ),
            TextButton(
              onPressed: () => setState(() {
                _register = !_register;
                _error = null;
              }),
              child: Text(_register ? 'عندك حساب؟ سجّل دخول' : 'جديد؟ افتح حساب'),
            ),
          ],
        ),
        if (_version.isNotEmpty)
          Center(child: Text(_version, style: TextStyle(fontSize: 11.5, color: c.dim2))),
      ],
    );
  }
}
