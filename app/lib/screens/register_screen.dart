import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Registro de una cuenta nueva (POST /api/auth/register).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _error;
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    setState(() => _serverErrors = {});
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiService.instance.register(_name.text, _email.text, _password.text);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainShell()), (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _serverErrors = e.fieldErrors;
        _error = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formKey.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/register.jpg', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .3, .55, 1],
                colors: [Color(0x66000000), Color(0x22000000), Color(0xDD0F0E0D), Color(0xFF0F0E0D)],
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: RoundButton(icon: Icons.arrow_back_rounded, glass: true, onTap: () => Navigator.pop(context)),
                ),
                SizedBox(height: MediaQuery.sizeOf(context).height * .2),
                Text('Crea tu\ncuenta.', style: serif(46, color: Colors.white, weight: FontWeight.w500, height: 1.02, spacing: -1.2)),
                const SizedBox(height: 10),
                Text('Empieza a organizar tu inventario en segundos.',
                    style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 15)),
                const SizedBox(height: 26),
                Glass(
                  radius: 30,
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      GlassField(
                        controller: _name,
                        hint: 'Nombre completo',
                        icon: Icons.person_outline_rounded,
                        capitalization: TextCapitalization.words,
                        validator: (v) => _serverErrors['name'] ?? ((v ?? '').trim().length < 2 ? 'Ingresa tu nombre' : null),
                      ),
                      const SizedBox(height: 12),
                      GlassField(
                        controller: _email,
                        hint: 'Correo electrónico',
                        icon: Icons.alternate_email_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => _serverErrors['email'] ??
                            (RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch((v ?? '').trim()) ? null : 'Correo inválido'),
                      ),
                      const SizedBox(height: 12),
                      GlassField(
                        controller: _password,
                        hint: 'Contraseña (mín. 6 caracteres)',
                        icon: Icons.lock_outline_rounded,
                        obscure: _obscure,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white70),
                        ),
                        validator: (v) => _serverErrors['password'] ?? ((v ?? '').length < 6 ? 'Mínimo 6 caracteres' : null),
                      ),
                      const SizedBox(height: 12),
                      GlassField(
                        controller: _confirm,
                        hint: 'Repite la contraseña',
                        icon: Icons.lock_reset_rounded,
                        obscure: _obscureConfirm,
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: Colors.white70),
                        ),
                        onSubmitted: (_) => _register(),
                        validator: (v) => v != _password.text ? 'Las contraseñas no coinciden' : null,
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_error!, style: const TextStyle(color: Color(0xFFFFC2B6), fontWeight: FontWeight.w600)),
                        ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _loading ? null : _register,
                        child: _loading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.6))
                            : const Text('Crear cuenta'),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text.rich(TextSpan(
                      text: '¿Ya tienes cuenta?  ',
                      style: TextStyle(color: Colors.white.withValues(alpha: .7)),
                      children: const [
                        TextSpan(text: 'Inicia sesión', style: TextStyle(color: Palette.gold, fontWeight: FontWeight.w800)),
                      ],
                    )),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
