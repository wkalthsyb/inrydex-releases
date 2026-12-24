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
  final _login = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _showPass = false;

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
      if (_register) {
        final em = _email.text.trim();
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(em)) {
          setState(() {
            _busy = false;
            _error = 'اكتب إيميل صح';
          });
          return;
        }
        if (_pass.text.length < 8) {
          setState(() {
            _busy = false;
            _error = 'الباسورد لازم 8 حروف على الأقل';
          });
          return;
        }
        if (_pass.text != _pass2.text) {
          setState(() {
            _busy = false;
            _error = 'كلمتين السر مش زي بعض';
          });
          return;
        }
      } else if (_login.text.trim().isEmpty || _pass.text.isEmpty) {
        setState(() {
          _busy = false;
          _error = 'اكتب الإيميل وكلمة السر';
        });
        return;
      }
      final res = await Api.instance.post(
        _register ? 'register' : 'login',
        _register
            ? {
                'name': _name.text.trim(),
                'email': _email.text.trim(),
                'pass': _pass.text,
                'role': _role,
                if (_cf.isNotEmpty) 'cf': _cf,
              }
            : {
                'login': _login.text.trim(),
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
    // ── شاشة الدخول/التسجيل ─────────────────────────────
    Widget field({
      required TextEditingController ctrl,
      required String label,
      required IconData icon,
      TextInputType? kb,
      bool pass = false,
      Widget? suffix,
    }) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        decoration: BoxDecoration(
          color: c.card2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.line, width: 1.4),
        ),
        child: TextField(
          controller: ctrl,
          keyboardType: kb,
          obscureText: pass && !_showPass,
          textDirection: (kb == TextInputType.emailAddress || pass) ? TextDirection.ltr : null,
          style: const TextStyle(fontSize: 14.5),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon, size: 19, color: c.dim2),
            suffixIcon: suffix,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          ),
        ),
      );
    }

    final eye = IconButton(
      icon: Icon(_showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 19, color: c.dim2),
      onPressed: () => setState(() => _showPass = !_showPass),
    );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 26),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                c.acc.withOpacity(0.22),
                c.card.withOpacity(0.0),
                c.acc2.withOpacity(0.18),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ServerConfig.siteName,
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 26, fontWeight: FontWeight.w800, color: c.acc)),
              const SizedBox(height: 6),
              Text(_register ? 'افتح حسابك واحجز في دقيقة' : 'أهلاً بيك تاني — سجّل دخولك',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.txt)),
              const SizedBox(height: 4),
              Text('تذاكرك وحجوزاتك كلها في حسابك، والدخول على البوابة بالـQR.',
                  style: TextStyle(fontSize: 12, color: c.dim)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.line),
                ),
                child: Row(
                  children: [
                    Expanded(child: _tab('دخول', !_register, () => setState(() { _register = false; _error = null; }))),
                    Expanded(child: _tab('حساب جديد', _register, () => setState(() { _register = true; _error = null; }))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_register) ...[
                field(ctrl: _name, label: 'الاسم بالكامل', icon: Icons.person_outline, kb: TextInputType.name),
                field(ctrl: _email, label: 'الإيميل', icon: Icons.mail_outline, kb: TextInputType.emailAddress),
              ] else
                field(ctrl: _login, label: 'الإيميل أو رقم الموبايل', icon: Icons.mail_outline, kb: TextInputType.emailAddress),
              field(ctrl: _pass, label: 'كلمة السر', icon: Icons.lock_outline, pass: true, suffix: eye),
              if (_register)
                field(ctrl: _pass2, label: 'تأكيد كلمة السر', icon: Icons.lock_outline, pass: true),
              if (_register) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _roleChip('مشتري', 'attendee', Icons.confirmation_number_outlined, c)),
                    const SizedBox(width: 8),
                    Expanded(child: _roleChip('منظّم فعاليات', 'organizer', Icons.dashboard_outlined, c)),
                  ],
                ),
              ],
              if (ServerConfig.captchaOn) ...[
                const SizedBox(height: 12),
                TurnstileBox(onToken: (t) => setState(() => _cf = t)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.bad.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.bad.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, size: 17, color: c.bad),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(colors: [c.acc, c.acc2]),
                    boxShadow: [BoxShadow(color: c.acc.withOpacity(0.28), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: TextButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(_register ? 'إنشاء الحساب' : 'دخول',
                            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, fontSize: 15.5, color: c.accTxt)),
                  ),
                ),
              ),
              if (ServerConfig.googleOn) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _googleBusy ? null : _google,
                    icon: _googleBusy
                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.g_mobiledata, size: 26),
                    label: const Text('الدخول بحساب جوجل'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: c.line, width: 1.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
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
                    child: const Text('نسيت كلمة السر؟'),
                  ),
                ],
              ),
              if (_version.isNotEmpty)
                Center(child: Text(_version, style: TextStyle(fontSize: 11.5, color: c.dim2))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(String label, bool on, VoidCallback tap) {
    final c = context.c;
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? c.acc : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w800,
                color: on ? c.accTxt : c.dim)),
      ),
    );
  }
}
