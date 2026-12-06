import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import 'common.dart';

/// Hoja inferior para configurar la URL de la API (emulador, celular o nube).
Future<bool?> showServerSheet(BuildContext context) => showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ServerSheet(),
    );

class _ServerSheet extends StatefulWidget {
  const _ServerSheet();

  @override
  State<_ServerSheet> createState() => _ServerSheetState();
}

class _ServerSheetState extends State<_ServerSheet> {
  final _api = ApiService.instance;
  late final _url = TextEditingController(text: _api.baseUrl);
  bool _testing = false;
  String? _result;
  bool _ok = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    try {
      final ms = await _api.ping(_url.text);
      setState(() {
        _ok = true;
        _result = 'Conectado · $ms ms';
      });
    } on ApiException catch (e) {
      setState(() {
        _ok = false;
        _result = e.message;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    await _api.setBaseUrl(_url.text);
    if (!mounted) return;
    Navigator.pop(context, true);
    showToast(context, 'Servidor guardado');
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.viewInsetsOf(context).bottom + 28),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Servidor de la API', style: serif(26, color: p.ink)),
        const SizedBox(height: 6),
        Text('Emulador: 10.0.2.2 · Celular: IP de tu PC en la misma Wi-Fi · o la URL en la nube.',
            style: TextStyle(color: p.muted, height: 1.4)),
        const SizedBox(height: 18),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: 'http://10.0.2.2:3000', prefixIcon: Icon(Icons.dns_rounded)),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (label, url) in [
            ('Emulador', 'http://10.0.2.2:3000'),
            ('Local', 'http://localhost:3000'),
            ('Celular', 'http://192.168.1.10:3000'),
          ])
            ActionChip(label: Text(label), onPressed: () => setState(() => _url.text = url)),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: _result == null
              ? const SizedBox(height: 18)
              : Container(
                  margin: const EdgeInsets.symmetric(vertical: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (_ok ? Palette.success : Palette.danger).withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    Icon(_ok ? Icons.check_circle_rounded : Icons.error_rounded, color: _ok ? Palette.success : Palette.danger),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_result!, style: const TextStyle(fontWeight: FontWeight.w600))),
                  ]),
                ),
        ),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.wifi_tethering_rounded),
              label: const Text('Probar'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: FilledButton(onPressed: _save, child: const Text('Guardar'))),
        ]),
      ]),
    );
  }
}
