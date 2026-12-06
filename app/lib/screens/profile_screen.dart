import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/server_sheet.dart';
import 'login_screen.dart';

/// Perfil del usuario y ajustes: tema, servidor, datos de ejemplo y cerrar sesión.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<bool> _confirm(BuildContext context, String title, String msg, String action, {bool danger = false}) async {
    final p = Palette.of(context);
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: serif(24, color: p.ink)),
        content: Text(msg, style: TextStyle(color: p.muted)),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  backgroundColor: danger ? Palette.danger : Palette.accent,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(action),
              ),
            ),
          ]),
        ],
      ),
    );
    return r == true;
  }

  Future<void> _logout(BuildContext context) async {
    if (!await _confirm(context, '¿Cerrar sesión?', 'Tendrás que ingresar de nuevo con tu correo y contraseña.', 'Salir', danger: true)) {
      return;
    }
    await ApiService.instance.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> _reset(BuildContext context) async {
    if (!await _confirm(context, '¿Restaurar datos?', 'Se reemplazará el inventario por los 19 productos de ejemplo.', 'Restaurar')) {
      return;
    }
    try {
      await ApiService.instance.resetData();
      if (context.mounted) showToast(context, 'Datos de ejemplo restaurados');
    } on ApiException catch (e) {
      if (context.mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ValueListenableBuilder<AppUser?>(
          valueListenable: ApiService.instance.user,
          builder: (_, u, _) => ListView(
            padding: EdgeInsets.zero,
            physics: const BouncingScrollPhysics(),
            children: [
              SizedBox(
                height: 250 + top,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(
                    bottom: 50,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(38)),
                      child: Stack(fit: StackFit.expand, children: [
                        Image.asset('assets/images/register.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -.3)),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x880F0E0D), Color(0xCC0F0E0D)],
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  Positioned(
                    top: top + 14,
                    left: 0,
                    right: 0,
                    child: Center(child: Text('Mi perfil', style: serif(20, color: Colors.white))),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Center(
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.bg, width: 6)),
                        child: Avatar(initials: u?.initials ?? '?', size: 104),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Center(child: Text(u?.name ?? '', style: serif(28, color: p.ink))),
              Center(child: Text(u?.email ?? '', style: TextStyle(color: p.muted))),
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _groupTitle(p, 'Apariencia'),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(24)),
                    child: ValueListenableBuilder<ThemeMode>(
                      valueListenable: themeMode,
                      builder: (_, mode, _) => Row(children: [
                        for (final (m, icon, label) in [
                          (ThemeMode.light, Icons.light_mode_outlined, 'Claro'),
                          (ThemeMode.dark, Icons.dark_mode_outlined, 'Oscuro'),
                          (ThemeMode.system, Icons.phone_android_rounded, 'Sistema'),
                        ])
                          Expanded(
                            child: Pressable(
                              onTap: () => themeMode.value = m,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  color: mode == m ? p.ink : Colors.transparent,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(children: [
                                  Icon(icon, color: mode == m ? p.bg : p.muted),
                                  const SizedBox(height: 4),
                                  Text(label,
                                      style: TextStyle(color: mode == m ? p.bg : p.muted, fontWeight: FontWeight.w700, fontSize: 12.5)),
                                ]),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  _groupTitle(p, 'Configuración'),
                  Container(
                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(24)),
                    child: Column(children: [
                      _tile(p, Icons.dns_outlined, 'Servidor de la API', ApiService.instance.baseUrl, () => showServerSheet(context)),
                      Divider(height: 1, indent: 70, color: p.line),
                      _tile(p, Icons.restart_alt_rounded, 'Restaurar datos de ejemplo', '19 productos con fotos reales', () => _reset(context)),
                      Divider(height: 1, indent: 70, color: p.line),
                      _tile(p, Icons.info_outline_rounded, 'Acerca de Vitrina', 'Versión 2.0 · Flutter + API REST', () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'Vitrina',
                          applicationVersion: '2.0.0',
                          applicationIcon: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(color: Palette.accent, borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.storefront_rounded, color: Colors.white),
                          ),
                          children: const [
                            Text('Aplicación de inventario con CRUD completo, inicio de sesión con JWT y fotos de productos, '
                                'conectada a una API REST en Node.js + Express.'),
                          ],
                        );
                      }),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: () => _logout(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Palette.danger,
                      side: BorderSide(color: Palette.danger.withValues(alpha: .4), width: 1.4),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Cerrar sesión'),
                  ),
                  const SizedBox(height: 130),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupTitle(Palette p, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 20, 6, 10),
        child: Text(t.toUpperCase(), style: TextStyle(color: p.muted, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.4)),
      );

  Widget _tile(Palette p, IconData icon, String title, String sub, VoidCallback onTap) => ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Palette.accent.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: Palette.accent),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
        subtitle: Text(sub, style: TextStyle(color: p.muted, fontSize: 12.5)),
        trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
      );
}
