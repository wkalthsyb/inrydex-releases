import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme.dart';
import 'core/session.dart';
import 'core/config.dart';
import 'screens/home.dart';

class TazkiraApp extends StatefulWidget {
  const TazkiraApp({super.key});

  @override
  State<TazkiraApp> createState() => _TazkiraAppState();
}

class _TazkiraAppState extends State<TazkiraApp> {
  ThemeMode _mode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    ServerConfig.load();
    Session.instance.load().then((m) {
      if (mounted) setState(() => _mode = Session.instance.themeMode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تذكرة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(AppColors.light, Brightness.light),
      darkTheme: buildTheme(AppColors.dark, Brightness.dark),
      themeMode: _mode,
      builder: (ctx, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: HomeScreen(
        onToggleTheme: () {
          final next = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
          setState(() => _mode = next);
          Session.instance.setTheme(next);
        },
        themeMode: _mode,
      ),
    );
  }
}
