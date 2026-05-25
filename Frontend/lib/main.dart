import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'landing_page.dart';
import 'login_page.dart';
import 'signup_page.dart';
import 'home_page.dart';
import 'session.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TONAS',

      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF315A67),
      ),

      locale: const Locale('tr', 'TR'),
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      routes: {
        "/": (_) => const _Bootstrap(),
        "/landing": (_) => const TonasLandingPage(),
        "/login": (_) => const LoginPage(),
        "/signup": (_) => const SignUpPage(),
      },

      initialRoute: "/",
    );
  }
}

class _Bootstrap extends StatelessWidget {
  const _Bootstrap();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Session.read(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = (snap.data ?? {}) as Map;
        final email = data['email'];

        if (email == null) return const TonasLandingPage();

        return HomePage(
          userName: data['userName'],
          email: data['email'],
          businessName: data['businessName'],
        );
      },
    );
  }
}