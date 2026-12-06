import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'product_form_screen.dart';
import 'profile_screen.dart';
import 'stats_screen.dart';

/// Contenedor principal con barra de navegación flotante.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _tabs = [
    (Icons.grid_view_rounded, 'Catálogo'),
    (Icons.insights_rounded, 'Resumen'),
    (Icons.favorite_rounded, 'Favoritos'),
    (Icons.person_rounded, 'Perfil'),
  ];

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  Future<void> _add() async {
    HapticFeedback.lightImpact();
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductFormScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final barColor = p.isDark ? const Color(0xFF26231F) : const Color(0xFF17140F);

    Widget item(int i) {
      final selected = i == _index;
      final (icon, label) = _tabs[i];
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _select(i),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? Palette.accent.withValues(alpha: .18) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 23, color: selected ? Palette.accent : Colors.white.withValues(alpha: .55)),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : Colors.white.withValues(alpha: .5),
              ),
              child: Text(label),
            ),
          ]),
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: const [HomeScreen(), StatsScreen(), FavoritesScreen(), ProfileScreen()],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            height: 74,
            decoration: BoxDecoration(
              color: barColor,
              border: Palette.of(context).isDark ? Border.all(color: Colors.white.withValues(alpha: .1)) : null,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 30, offset: const Offset(0, 12))],
            ),
            child: Row(children: [
              item(0),
              item(1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: _add,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Palette.accent,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Palette.accent.withValues(alpha: .5), blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
                  ),
                ),
              ),
              item(2),
              item(3),
            ]),
          ),
        ),
      ),
    );
  }
}
