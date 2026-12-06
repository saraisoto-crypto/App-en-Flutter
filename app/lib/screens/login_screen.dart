import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/server_sheet.dart';
import 'main_shell.dart';
import 'register_screen.dart';

/// Inicio de sesión sobre una foto a pantalla completa con efecto "Ken Burns".
class LoginScreen extends StatefulWidget {
  final bool expired;
  const LoginScreen({super.key, this.expired = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  late final _zoom = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat(reverse: true);
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void initState() {
    super.initState();
    if (widget.expired) _error = 'Tu sesión expiró. Vuelve a ingresar.';
  }

  @override
  void dispose() {
    _zoom.dispose();
    _intro.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiService.instance.login(_email.text, _password.text);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, _, _) => const MainShell(),
          transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
        ),
        (_) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  void _useDemo() {
    _email.text = 'demo@vitrina.pe';
    _password.text = 'Vitrina2026';
    _login();
  }

  Animation<double> _step(double a, double b) =>
      CurvedAnimation(parent: _intro, curve: Interval(a, b, curve: Curves.easeOutCubic));

  Widget _reveal(Widget child, double a, double b) {
    final anim = _step(a, b);
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(anim), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Stack(fit: StackFit.expand, children: [
          AnimatedBuilder(
            animation: _zoom,
            builder: (_, child) => Transform.scale(
              scale: 1.05 + _zoom.value * .12,
              alignment: Alignment(0.2, -0.4 + _zoom.value * .3),
              child: child,
            ),
            child: Image.asset('assets/images/login.jpg', fit: BoxFit.cover, alignment: const Alignment(0.15, 0)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .35, .62, 1],
                colors: [Color(0x55000000), Color(0x11000000), Color(0xCC0F0E0D), Color(0xFF0F0E0D)],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 0),
              child: Row(children: [
                _reveal(
                  Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: Palette.accent, borderRadius: BorderRadius.circular(13)),
                      child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Text('Vitrina', style: serif(22, color: Colors.white)),
                  ]),
                  0,
                  .5,
                ),
                const Spacer(),
                RoundButton(icon: Icons.tune_rounded, glass: true, tooltip: 'Servidor', onTap: () => showServerSheet(context)),
              ]),
            ),
          ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            left: 0,
            right: 0,
            bottom: bottom > 0 ? bottom + 12 : 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    // El título se pliega con el teclado abierto, pero sigue en el árbol de widgets:
                    // así el formulario no se reconstruye y el campo no pierde el foco.
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      alignment: Alignment.topLeft,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.topLeft,
                          heightFactor: bottom > 0 ? 0 : 1,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            _reveal(
                              Text('Tu tienda,\nen tu bolsillo.',
                                  style: serif(44, color: Colors.white, weight: FontWeight.w500, height: 1.02, spacing: -1.2)),
                              .1,
                              .6,
                            ),
                            const SizedBox(height: 12),
                            _reveal(
                              Text('Controla productos, stock y ventas desde cualquier lugar.',
                                  style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 15, height: 1.4)),
                              .2,
                              .7,
                            ),
                            const SizedBox(height: 26),
                          ]),
                        ),
                      ),
                    ),
                    _reveal(
                      Glass(
                        radius: 30,
                        padding: const EdgeInsets.all(18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          GlassField(
                            controller: _email,
                            hint: 'Correo electrónico',
                            icon: Icons.alternate_email_rounded,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) => (v == null || !v.contains('@')) ? 'Ingresa un correo válido' : null,
                          ),
                          const SizedBox(height: 12),
                          GlassField(
                            controller: _password,
                            hint: 'Contraseña',
                            icon: Icons.lock_outline_rounded,
                            obscure: _obscure,
                            onSubmitted: (_) => _login(),
                            suffix: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  color: Colors.white70),
                            ),
                            validator: (v) => (v == null || v.isEmpty) ? 'Ingresa tu contraseña' : null,
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            child: _error == null
                                ? const SizedBox(height: 16)
                                : Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: Row(children: [
                                      const Icon(Icons.error_outline_rounded, color: Color(0xFFFF9C8A), size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(_error!,
                                            style: const TextStyle(color: Color(0xFFFFC2B6), fontWeight: FontWeight.w600)),
                                      ),
                                    ]),
                                  ),
                          ),
                          FilledButton(
                            onPressed: _loading ? null : _login,
                            style: FilledButton.styleFrom(disabledBackgroundColor: Palette.accent.withValues(alpha: .6)),
                            child: _loading
                                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.6))
                                : const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Text('Ingresar'),
                                    SizedBox(width: 10),
                                    Icon(Icons.arrow_forward_rounded),
                                  ]),
                          ),
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: _loading ? null : _useDemo,
                            icon: const Icon(Icons.bolt_rounded, color: Palette.gold, size: 20),
                            label: const Text('Entrar con la cuenta demo',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                      .3,
                      .85,
                    ),
                    const SizedBox(height: 16),
                    _reveal(
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                          child: Text.rich(TextSpan(
                            text: '¿No tienes cuenta?  ',
                            style: TextStyle(color: Colors.white.withValues(alpha: .7)),
                            children: const [
                              TextSpan(text: 'Crear cuenta', style: TextStyle(color: Palette.gold, fontWeight: FontWeight.w800)),
                            ],
                          )),
                        ),
                      ),
                      .5,
                      1,
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Campo de texto translúcido para usar sobre fotos.
class GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization capitalization;

  const GlassField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
    this.validator,
    this.onSubmitted,
    this.capitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: c, width: w));
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      textCapitalization: capitalization,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      cursorColor: Palette.gold,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: .55)),
        prefixIcon: Icon(icon, color: Colors.white70),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.black.withValues(alpha: .25),
        errorStyle: const TextStyle(color: Color(0xFFFFC2B6), fontWeight: FontWeight.w600),
        border: b(Colors.white24),
        enabledBorder: b(Colors.white24),
        focusedBorder: b(Palette.gold, 1.6),
        errorBorder: b(const Color(0xFFFF9C8A)),
        focusedErrorBorder: b(const Color(0xFFFF9C8A), 1.6),
      ),
    );
  }
}
