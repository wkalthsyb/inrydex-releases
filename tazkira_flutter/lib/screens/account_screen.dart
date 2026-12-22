import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/session.dart';
import '../core/theme.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _register = false;
  bool _busy = false;
  String? _error;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();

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
              }
            : {'phone': _phone.text.trim(), 'pass': _pass.text},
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

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final u = Session.instance.user;
    if (u != null) {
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
                  child: Text(
                    (u['name'] ?? '؟').toString().characters.first,
                    style: TextStyle(color: c.accTxt, fontWeight: FontWeight.w800, fontFamily: 'Cairo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((u['name'] ?? '').toString(),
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
          const SizedBox(height: 10),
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
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => setState(() {
            _register = !_register;
            _error = null;
          }),
          child: Text(_register ? 'عندك حساب؟ سجّل دخول' : 'جديد؟ افتح حساب'),
        ),
      ],
    );
  }
}
