import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/api.dart';
import '../core/theme.dart';

/// ملف المنظّم: الاسم، الشركة، النشاط، الموبايل، نبذة، ولوجو — كله قابل للتعديل من التطبيق
class OrgProfileScreen extends StatefulWidget {
  const OrgProfileScreen({super.key});

  @override
  State<OrgProfileScreen> createState() => _OrgProfileScreenState();
}

class _OrgProfileScreenState extends State<OrgProfileScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String _logoUrl = '';
  String? _logoB64;
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _activity = TextEditingController();
  final _phone = TextEditingController();
  final _bio = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.instance.get('org/profile');
      final p = (r['profile'] as Map).cast<String, dynamic>();
      setState(() {
        _name.text = (p['name'] ?? '').toString();
        _company.text = (p['company'] ?? '').toString();
        _activity.text = (p['activity'] ?? '').toString();
        _phone.text = (p['phone'] ?? '').toString();
        _bio.text = (p['bio'] ?? '').toString();
        _logoUrl = (p['logo'] ?? '').toString();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pickLogo() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 700, imageQuality: 82);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 1400 * 1024) {
        setState(() => _error = 'اللوجو كبير — اختار صورة أصغر');
        return;
      }
      final ext = x.path.toLowerCase().endsWith('.png') ? 'png' : 'jpeg';
      setState(() {
        _logoB64 = 'data:image/$ext;base64,${base64Encode(bytes)}';
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'مقدرناش نفتح الصور: $e');
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.instance.post('org/profile', {
        'name': _name.text.trim(),
        'company': _company.text.trim(),
        'activity': _activity.text.trim(),
        'phone': _phone.text.trim(),
        'bio': _bio.text.trim(),
        if (_logoB64 != null) 'logo': _logoB64,
      });
      if (mounted) Navigator.of(context).pop(true);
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
    return Scaffold(
      appBar: AppBar(title: const Text('ملف المنظّم')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: c.card2,
                        child: ClipOval(
                          child: _logoB64 != null
                              ? Image.memory(base64Decode(_logoB64!.split(',').last), width: 80, height: 80, fit: BoxFit.cover)
                              : (_logoUrl.isNotEmpty
                                  ? CachedNetworkImage(imageUrl: _logoUrl, width: 80, height: 80, fit: BoxFit.cover)
                                  : Icon(Icons.storefront, size: 34, color: c.dim)),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _pickLogo,
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('اختيار اللوجو'),
                      ),
                    ],
                  ),
                ),
                TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم')),
                const SizedBox(height: 10),
                TextField(controller: _company, decoration: const InputDecoration(labelText: 'اسم الشركة أو الكيان')),
                const SizedBox(height: 10),
                TextField(controller: _activity, decoration: const InputDecoration(labelText: 'النشاط (حفلات، مسرح، مؤتمرات...)')),
                const SizedBox(height: 10),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الموبايل'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _bio,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'نبذة عنك (تظهر للمشتري)'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5)),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('حفظ'),
                ),
              ],
            ),
    );
  }
}
