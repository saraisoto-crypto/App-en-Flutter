import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product.dart';
import '../screens/product_detail_screen.dart';
import '../screens/product_form_screen.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'common.dart';

/// Abre el detalle con transición suave (la foto "vuela" con Hero).
Future<void> openDetail(BuildContext context, Product p, String heroTag) => Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => ProductDetailScreen(product: p, heroTag: heroTag),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );

/// Tarjeta de producto con foto real sobre fondo del color de su categoría.
class ProductCard extends StatelessWidget {
  final Product product;
  final String heroPrefix;
  final ValueChanged<Product>? onChanged;

  const ProductCard({super.key, required this.product, this.heroPrefix = 'home', this.onChanged});

  String get _tag => '$heroPrefix-${product.id}';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final style = CategoryStyle.of(product.category);
    return Pressable(
      onTap: () => openDetail(context, product, _tag),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        showProductActions(context, product);
      },
      child: Container(
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(28)),
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(color: style.tint(context), borderRadius: BorderRadius.circular(22)),
              child: Stack(children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 26, 14, 10),
                    child: Hero(
                      tag: _tag,
                      child: ProductImage(path: product.image, category: product.category),
                    ),
                  ),
                ),
                if (product.level != StockLevel.ok)
                  Positioned(left: 8, top: 8, child: StockBadge(product: product, solid: true)),
                Positioned(
                  right: 6,
                  top: 6,
                  child: _FavButton(product: product, onChanged: onChanged),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 6, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: p.ink)),
              const SizedBox(height: 2),
              Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(money(product.price), style: serif(18, color: p.ink, weight: FontWeight.w700)),
                  ),
                ),
                Icon(style.icon, size: 16, color: style.strong),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FavButton extends StatefulWidget {
  final Product product;
  final ValueChanged<Product>? onChanged;
  const _FavButton({required this.product, this.onChanged});

  @override
  State<_FavButton> createState() => _FavButtonState();
}

class _FavButtonState extends State<_FavButton> {
  late bool _fav = widget.product.favorite;

  @override
  void didUpdateWidget(_FavButton old) {
    super.didUpdateWidget(old);
    _fav = widget.product.favorite;
  }

  Future<void> _toggle() async {
    HapticFeedback.lightImpact();
    setState(() => _fav = !_fav);
    try {
      final r = await ApiService.instance.patchProduct(widget.product.id!, {'favorite': _fav});
      widget.onChanged?.call(r);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _fav = !_fav);
      showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: _toggle,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), shape: BoxShape.circle),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Icon(
            _fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            key: ValueKey(_fav),
            size: 18,
            color: _fav ? Palette.accent : const Color(0xFF17140F),
          ),
        ),
      ),
    );
  }
}

/// Menú de acciones (mantener presionado): editar, favorito o eliminar.
Future<void> showProductActions(BuildContext context, Product product) async {
  final api = ApiService.instance;
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) {
      final p = Palette.of(ctx);
      Widget tile(String id, IconData icon, String label, {Color? color}) => ListTile(
            onTap: () => Navigator.pop(ctx, id),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: (color ?? p.ink).withValues(alpha: .08), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color ?? p.ink),
            ),
            title: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: color ?? p.ink)),
          );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: CategoryStyle.of(product.category).tint(ctx), borderRadius: BorderRadius.circular(16)),
                child: ProductImage(path: product.image, category: product.category, iconSize: 22),
              ),
              title: Text(product.name, style: serif(20, color: p.ink)),
              subtitle: Text(money(product.price)),
            ),
            const Divider(height: 24),
            tile('edit', Icons.edit_rounded, 'Editar producto'),
            tile('fav', product.favorite ? Icons.heart_broken_rounded : Icons.favorite_rounded,
                product.favorite ? 'Quitar de favoritos' : 'Agregar a favoritos'),
            tile('delete', Icons.delete_outline_rounded, 'Eliminar', color: Palette.danger),
          ]),
        ),
      );
    },
  );
  if (!context.mounted || action == null) return;

  try {
    switch (action) {
      case 'edit':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)));
      case 'fav':
        await api.patchProduct(product.id!, {'favorite': !product.favorite});
        if (context.mounted) showToast(context, product.favorite ? 'Quitado de favoritos' : 'Agregado a favoritos');
      case 'delete':
        await deleteWithUndo(context, product);
    }
  } on ApiException catch (e) {
    if (context.mounted) showToast(context, e.message, error: true);
  }
}

/// Elimina (DELETE) y ofrece "Deshacer" (vuelve a crearlo con POST).
Future<void> deleteWithUndo(BuildContext context, Product product) async {
  final api = ApiService.instance;
  final messenger = ScaffoldMessenger.of(context);
  await api.deleteProduct(product.id!);
  HapticFeedback.mediumImpact();
  if (!context.mounted) return;
  showToast(
    context,
    '“${product.name}” eliminado',
    action: SnackBarAction(
      label: 'DESHACER',
      onPressed: () async {
        try {
          await api.createProduct(product);
        } on ApiException catch (e) {
          messenger.showSnackBar(SnackBar(content: Text(e.message)));
        }
      },
    ),
  );
}
