import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Crear (POST) o editar (PUT) un producto, con foto desde la galería o la cámara.
class ProductFormScreen extends StatefulWidget {
  final Product? product;
  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(text: widget.product?.price.toStringAsFixed(2));
  late final _stock = TextEditingController(text: '${widget.product?.stock ?? 1}');
  late final _desc = TextEditingController(text: widget.product?.description);
  late String _category = widget.product?.category ?? 'Tecnología';
  late bool _favorite = widget.product?.favorite ?? false;
  late String _image = widget.product?.image ?? '';
  Uint8List? _newImage;
  String _newImageName = 'foto.jpg';
  bool _saving = false;
  String _status = '';
  Map<String, String> _serverErrors = {};

  bool get _isEdit => widget.product != null;

  @override
  void dispose() {
    for (final c in [_name, _price, _stock, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1400, imageQuality: 85);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _newImage = bytes;
        _newImageName = file.name;
      });
    } catch (_) {
      if (mounted) showToast(context, 'No se pudo abrir la ${source == ImageSource.camera ? 'cámara' : 'galería'}', error: true);
    }
  }

  void _photoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        final p = Palette.of(ctx);
        Widget opt(IconData icon, String label, VoidCallback onTap, {Color? color}) => ListTile(
              onTap: () {
                Navigator.pop(ctx);
                onTap();
              },
              leading: Icon(icon, color: color ?? p.ink),
              title: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: color ?? p.ink)),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              opt(Icons.photo_library_outlined, 'Elegir de la galería', () => _pick(ImageSource.gallery)),
              opt(Icons.photo_camera_outlined, 'Tomar una foto', () => _pick(ImageSource.camera)),
              if (_newImage != null || _image.isNotEmpty)
                opt(Icons.hide_image_outlined, 'Quitar foto', () => setState(() {
                      _newImage = null;
                      _image = '';
                    }), color: Palette.danger),
            ]),
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _serverErrors = {});
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _saving = true);
    final api = ApiService.instance;
    try {
      var image = _image;
      if (_newImage != null) {
        setState(() => _status = 'Subiendo foto…');
        image = await api.uploadImage(_newImage!, _newImageName);
      }
      setState(() => _status = 'Guardando…');
      final data = Product(
        id: widget.product?.id,
        name: _name.text.trim(),
        category: _category,
        price: double.parse(_price.text.replaceAll(',', '.')),
        stock: int.parse(_stock.text),
        description: _desc.text.trim(),
        image: image,
        favorite: _favorite,
      );
      final saved = _isEdit ? await api.updateProduct(data) : await api.createProduct(data);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      showToast(context, _isEdit ? 'Cambios guardados' : '“${saved.name}” agregado a tu vitrina');
      Navigator.pop(context, saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverErrors = e.fieldErrors;
      });
      _formKey.currentState!.validate();
      showToast(context, e.message, error: true);
    }
  }

  void _bump(int d) {
    HapticFeedback.selectionClick();
    final v = ((int.tryParse(_stock.text) ?? 0) + d).clamp(0, 99999);
    setState(() => _stock.text = '$v');
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final style = CategoryStyle.of(_category);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Editar producto' : 'Nuevo producto')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 130),
          children: [
            // ---------- Foto ----------
            Pressable(
              onTap: _photoOptions,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                height: 250,
                decoration: BoxDecoration(color: style.tint(context), borderRadius: BorderRadius.circular(30)),
                child: Stack(children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _newImage != null
                            ? ClipRRect(
                                key: const ValueKey('new'),
                                borderRadius: BorderRadius.circular(18),
                                child: Image.memory(_newImage!, fit: BoxFit.contain),
                              )
                            : _image.isNotEmpty
                                ? ProductImage(key: ValueKey(_image), path: _image, category: _category)
                                : Column(key: const ValueKey('empty'), mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Container(
                                      width: 70,
                                      height: 70,
                                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .7), shape: BoxShape.circle),
                                      child: Icon(Icons.add_a_photo_outlined, color: style.strong, size: 30),
                                    ),
                                    const SizedBox(height: 12),
                                    Text('Agregar foto', style: serif(20, color: p.ink)),
                                    Text('Galería o cámara', style: TextStyle(color: p.muted, fontSize: 13)),
                                  ]),
                      ),
                    ),
                  ),
                  if (_newImage != null || _image.isNotEmpty)
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(30)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.photo_camera_outlined, size: 17, color: p.bg),
                          const SizedBox(width: 6),
                          Text('Cambiar', style: TextStyle(color: p.bg, fontWeight: FontWeight.w800, fontSize: 13)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 24),

            _label(p, 'Nombre del producto'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(hintText: 'Ej. Zapatillas urbanas', counterText: ''),
              validator: (v) => _serverErrors['name'] ?? ((v ?? '').trim().length < 2 ? 'Ingresa al menos 2 caracteres' : null),
            ),
            const SizedBox(height: 20),

            _label(p, 'Categoría'),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: CategoryStyle.names.map((c) {
                final s = CategoryStyle.of(c);
                final selected = c == _category;
                return Pressable(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _category = c);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: selected ? p.ink : p.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: selected ? p.ink : p.line),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(s.icon, size: 18, color: selected ? p.bg : s.strong),
                      const SizedBox(width: 7),
                      Text(c, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? p.bg : p.ink)),
                    ]),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _label(p, 'Precio'),
                  TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    decoration: const InputDecoration(hintText: '0.00', prefixText: 'S/  '),
                    validator: (v) {
                      if (_serverErrors['price'] != null) return _serverErrors['price'];
                      final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (n == null) return 'Precio inválido';
                      if (n < 0) return 'Debe ser ≥ 0';
                      return null;
                    },
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _label(p, 'Stock'),
                  TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(vertical: 17),
                      prefixIcon: IconButton(icon: const Icon(Icons.remove_rounded), onPressed: () => _bump(-1)),
                      suffixIcon: IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _bump(1)),
                    ),
                    validator: (v) => _serverErrors['stock'] ?? (int.tryParse(v ?? '') == null ? 'Requerido' : null),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 20),

            _label(p, 'Descripción'),
            TextFormField(
              controller: _desc,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Material, talla, color, marca…'),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(22)),
              child: SwitchListTile(
                value: _favorite,
                onChanged: (v) => setState(() => _favorite = v),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                secondary: Icon(_favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: Palette.accent),
                title: const Text('Destacar en favoritos', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Aparecerá en el carrusel del inicio', style: TextStyle(color: p.muted, fontSize: 12.5)),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(disabledBackgroundColor: Palette.accent.withValues(alpha: .6)),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _saving
                  ? Row(key: const ValueKey(1), mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4)),
                      const SizedBox(width: 12),
                      Text(_status, style: const TextStyle(color: Colors.white)),
                    ])
                  : Row(key: const ValueKey(0), mainAxisSize: MainAxisSize.min, children: [
                      Icon(_isEdit ? Icons.check_rounded : Icons.add_rounded),
                      const SizedBox(width: 10),
                      Text(_isEdit ? 'Guardar cambios' : 'Agregar a mi vitrina'),
                    ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(Palette p, String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 9),
        child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, color: p.ink, fontSize: 14)),
      );
}
