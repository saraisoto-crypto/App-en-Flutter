import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'product_form_screen.dart';

/// Detalle: foto grande, precio, control de stock (PATCH), editar (PUT) y eliminar (DELETE).
class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final String heroTag;
  const ProductDetailScreen({super.key, required this.product, required this.heroTag});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _api = ApiService.instance;
  late Product _p = widget.product;
  bool _busy = false;

  Future<void> _patch(Map<String, dynamic> changes, Product optimistic) async {
    final before = _p;
    setState(() => _p = optimistic);
    try {
      final updated = await _api.patchProduct(_p.id!, changes);
      if (mounted) setState(() => _p = updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _p = before);
      showToast(context, e.message, error: true);
    }
  }

  void _stock(int d) {
    final next = (_p.stock + d).clamp(0, 99999);
    if (next == _p.stock) return;
    HapticFeedback.selectionClick();
    _patch({'stock': next}, _p.copyWith(stock: next));
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<Product>(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: _p)),
    );
    if (saved != null && mounted) setState(() => _p = saved);
  }

  Future<void> _delete() async {
    final p = Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: Palette.danger.withValues(alpha: .12), shape: BoxShape.circle),
          child: const Icon(Icons.delete_outline_rounded, color: Palette.danger, size: 32),
        ),
        title: Text('¿Eliminar producto?', style: serif(24, color: p.ink)),
        content: Text('“${_p.name}” se quitará de tu inventario.', textAlign: TextAlign.center, style: TextStyle(color: p.muted)),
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
                style: FilledButton.styleFrom(backgroundColor: Palette.danger, minimumSize: const Size(0, 50)),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Eliminar'),
              ),
            ),
          ]),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final nav = Navigator.of(context);
      await deleteWithUndo(context, _p);
      nav.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final style = CategoryStyle.of(_p.category);
    final tint = style.tint(context);
    final h = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: tint,
      body: Stack(children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: h * .5,
                child: Stack(alignment: Alignment.center, children: [
                  // Círculo decorativo detrás de la foto
                  Container(
                    width: h * .36,
                    height: h * .36,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: p.isDark ? .05 : .5)),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(40, MediaQuery.paddingOf(context).top + 50, 40, 40),
                    child: Hero(
                      tag: widget.heroTag,
                      child: ProductImage(path: _p.image, category: _p.category, iconSize: 90),
                    ),
                  ),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                constraints: BoxConstraints(minHeight: h * .5),
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 130),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(20)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(style.icon, size: 15, color: style.strong),
                        const SizedBox(width: 6),
                        Text(_p.category, style: TextStyle(color: style.strong, fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ]),
                    ),
                    const Spacer(),
                    StockBadge(product: _p),
                  ]),
                  const SizedBox(height: 16),
                  Text(_p.name, style: serif(32, color: p.ink, height: 1.05, spacing: -1)),
                  const SizedBox(height: 10),
                  Text(money(_p.price), style: serif(28, color: Palette.accent, weight: FontWeight.w700)),
                  if (_p.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(_p.description, style: TextStyle(fontSize: 15.5, height: 1.55, color: p.muted)),
                  ],
                  const SizedBox(height: 24),
                  _stockCard(p),
                  const SizedBox(height: 14),
                  Row(children: [
                    _info(p, Icons.account_balance_wallet_outlined, 'Valor en stock', money(_p.totalValue)),
                    const SizedBox(width: 12),
                    _info(p, Icons.history_rounded, 'Actualizado', _date(_p.updatedAt)),
                  ]),
                  if (_p.createdBy != null) ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      Icon(Icons.person_outline_rounded, size: 16, color: p.muted),
                      const SizedBox(width: 6),
                      Text('Registrado por ${_p.createdBy}', style: TextStyle(color: p.muted, fontSize: 13)),
                    ]),
                  ],
                ]),
              ),
            ),
          ],
        ),
        // Botones superiores
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              RoundButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
              const Spacer(),
              RoundButton(
                icon: _p.favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                iconColor: _p.favorite ? Palette.accent : null,
                tooltip: 'Favorito',
                onTap: () {
                  HapticFeedback.lightImpact();
                  _patch({'favorite': !_p.favorite}, _p.copyWith(favorite: !_p.favorite));
                },
              ),
            ]),
          ),
        ),
        // Barra inferior de acciones
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.paddingOf(context).bottom + 14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 24, offset: const Offset(0, -6))],
            ),
            child: Row(children: [
              Pressable(
                onTap: _busy ? null : _delete,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Palette.danger.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: _busy
                      ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.delete_outline_rounded, color: Palette.danger),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: p.ink, foregroundColor: p.bg),
                  onPressed: _busy ? null : _edit,
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Editar producto'),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _stockCard(Palette p) {
    final color = switch (_p.level) {
      StockLevel.out => Palette.danger,
      StockLevel.low => Palette.warning,
      StockLevel.ok => Palette.success,
    };
    final ratio = (_p.stock / 30).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(26)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Stock disponible', style: TextStyle(color: p.muted, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text('${_p.stock} uds.', key: ValueKey(_p.stock), style: serif(26, color: p.ink, weight: FontWeight.w700)),
            ),
          ]),
          const Spacer(),
          _stepBtn(p, Icons.remove_rounded, () => _stock(-1)),
          const SizedBox(width: 10),
          _stepBtn(p, Icons.add_rounded, () => _stock(1), filled: true),
        ]),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: ratio),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 10,
              color: color,
              backgroundColor: color.withValues(alpha: .14),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _stepBtn(Palette p, IconData icon, VoidCallback onTap, {bool filled = false}) => Pressable(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: filled ? Palette.accent : p.surfaceAlt,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: filled ? Colors.white : p.ink),
        ),
      );

  Widget _info(Palette p, IconData icon, String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: Palette.accent, size: 22),
            const SizedBox(height: 12),
            Text(label, style: TextStyle(fontSize: 12, color: p.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: p.ink))),
          ]),
        ),
      );

  String _date(DateTime? d) {
    if (d == null) return '–';
    const m = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'set', 'oct', 'nov', 'dic'];
    final l = d.toLocal();
    return '${l.day} ${m[l.month - 1]} · ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }
}
