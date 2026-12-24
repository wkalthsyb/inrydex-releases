import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'scanner/api.dart';
import 'scanner/events.dart';
import 'scanner/login.dart';
import 'scanner/scan.dart';
import 'scanner/store.dart';
import 'scanner/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ScannerApp());
}

class ScannerApp extends StatefulWidget {
  const ScannerApp({super.key});
  @override
  State<ScannerApp> createState() => _ScannerAppState();
}

class _ScannerAppState extends State<ScannerApp> {
  final _store = ScannerStore();
  final _api = ScannerApi();
  bool _boot = true;
  bool _logged = false;
  Map<String, dynamic>? _event;

  @override
  void initState() {
    super.initState();
    _bootNow();
  }

  Future<void> _bootNow() async {
    final t = await _store.token();
    setState(() {
      _api.token = t;
      _logged = t != null && t.isNotEmpty;
      _boot = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (_boot) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator(color: kGold)));
    } else if (!_logged) {
      home = ScannerLogin(api: _api, store: _store, onDone: () => setState(() => _logged = true));
    } else if (_event == null) {
      home = ScannerEvents(api: _api, store: _store, onPick: (e) => setState(() => _event = e));
    } else {
      home = ScanScreen(api: _api, store: _store, event: _event!);
    }

    return MaterialApp(
      title: 'ماسح التذاكر',
      debugShowCheckedModeBanner: false,
      theme: scannerTheme(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (ctx, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home,
    );
  }
}
