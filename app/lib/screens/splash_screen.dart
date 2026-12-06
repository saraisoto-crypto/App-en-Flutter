import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Pantalla de bienvenida: foto de fondo, logo animado y verificación de la sesión.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final results = await Future.wait([
      ApiService.instance.restoreSession(),
      Future.delayed(const Duration(milliseconds: 1900)),
    ]);
    if (!mounted) return;
    final logged = results[0] as bool;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (_, _, _) => logged ? const MainShell() : const LoginScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _c, curve: const Interval(.15, .8, curve: Curves.easeOut));
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.scale(scale: 1.15 - _c.value * .15, child: child),
          child: Image.asset('assets/images/splash.jpg', fit: BoxFit.cover),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66000000), Color(0xCC0F0E0D), Color(0xFF0F0E0D)],
            ),
          ),
        ),
        Center(
          child: FadeTransition(
            opacity: fade,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .15), end: Offset.zero).animate(fade),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: Palette.accent,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Palette.accent.withValues(alpha: .5), blurRadius: 40)],
                  ),
                  child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 24),
                Text('Vitrina', style: serif(56, color: Colors.white, weight: FontWeight.w500, spacing: -1.5)),
                const SizedBox(height: 6),
                Text('TU INVENTARIO, A LA VISTA',
                    style: TextStyle(color: Colors.white.withValues(alpha: .7), letterSpacing: 4, fontSize: 11.5, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 60,
          child: FadeTransition(
            opacity: fade,
            child: const Center(
              child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: Palette.gold)),
            ),
          ),
        ),
      ]),
    );
  }
}
