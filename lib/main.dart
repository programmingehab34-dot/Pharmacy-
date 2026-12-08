import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/design_system_screen.dart';

void main() => runApp(const AlOlaPharmacyApp());

class AlOlaPharmacyApp extends StatelessWidget {
  const AlOlaPharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Al-Ola Pharmacy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Color(0xFF1C6090),
          brightness: Brightness.light,
        ).copyWith(
          primary: Color(0xFF1C6090),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFFA7391E),
          onSecondary: Color(0xFFFFFFFF),
          tertiary: Color(0xFF7D5400),
          onTertiary: Color(0xFFFFFFFF),
          background: Color(0xFFF8F9FE),
          onBackground: Color(0xFF161C23),
          surface: Color(0xFFF8F9FE),
          onSurface: Color(0xFF161C23),
          error: Color(0xFFBA1A1A),
          onError: Color(0xFFFFFFFF),
        ),
        textTheme: GoogleFonts.cairoTextTheme(
          Theme.of(context).textTheme,
        ),
        scaffoldBackgroundColor: Color(0xFFF8F9FE),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Color(0xFF1C6090),
          brightness: Brightness.dark,
        ).copyWith(
          primary: Color(0xFF96CCFF),
          onPrimary: Color(0xFF003353),
          secondary: Color(0xFFffb4a2),
          onSecondary: Color(0xFF621100),
          background: Color(0xFF004A75),
          onBackground: Color(0xFFFFFFFF),
          surface: Color(0xFF004A75),
          onSurface: Color(0xFFFFFFFF),
        ),
      ),
      themeMode: ThemeMode.light,
      home: const HomeScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/cart': (context) => const CartScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/design-system': (context) => const DesignSystemScreen(),
      },
    );
  }
}