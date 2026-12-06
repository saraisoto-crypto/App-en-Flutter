import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';

/// Foto de un producto desde la API, con aparición suave y respaldo si falla.
class ProductImage extends StatelessWidget {
  final String path;
  final String category;
  final BoxFit fit;
  final double iconSize;

  const ProductImage({super.key, required this.path, required this.category, this.fit = BoxFit.contain, this.iconSize = 40});

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(category);
    final fallback = Center(child: Icon(style.icon, size: iconSize, color: style.strong.withValues(alpha: .55)));
    if (path.isEmpty) return fallback;
    return Image.network(
      ApiService.instance.imageUrl(path),
      fit: fit,
      gaplessPlayback: true,
      frameBuilder: (_, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              child: child,
            ),
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// Panel de vidrio esmerilado (para usar sobre fotos).
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double opacity;
  final double blur;

  const Glass({super.key, required this.child, this.radius = 24, this.padding = const EdgeInsets.all(16), this.opacity = .14, this.blur = 18});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: .22)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Botón redondo (vidrio sobre fotos o sólido sobre fondos claros).
class RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool glass;
  final Color? color;
  final Color? iconColor;
  final double size;
  final String? tooltip;

  const RoundButton({super.key, required this.icon, this.onTap, this.glass = false, this.color, this.iconColor, this.size = 46, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final iconW = Icon(icon, size: size * .46, color: iconColor ?? (glass ? Colors.white : p.ink));
    Widget body = glass
        ? Glass(radius: size, padding: EdgeInsets.zero, opacity: .18, child: SizedBox.square(dimension: size, child: iconW))
        : Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color ?? p.surface,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: iconW,
          );
    body = Pressable(onTap: onTap, child: body);
    return tooltip == null ? body : Tooltip(message: tooltip!, child: body);
  }
}

/// Encoge levemente al presionar (sensación táctil).
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? .95 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Etiqueta del nivel de stock.
class StockBadge extends StatelessWidget {
  final Product product;
  final bool solid;
  const StockBadge({super.key, required this.product, this.solid = false});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (product.level) {
      StockLevel.out => ('Agotado', Palette.danger),
      StockLevel.low => ('Quedan ${product.stock}', Palette.warning),
      StockLevel.ok => ('${product.stock} en stock', Palette.success),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: solid ? Colors.white : color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: solid ? Colors.white : color, fontSize: 11.5, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

/// Bloque animado (shimmer) para la carga.
class Skeleton extends StatefulWidget {
  final double? height, width;
  final double radius;
  const Skeleton({super.key, this.height, this.width, this.radius = 20});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-2 + _c.value * 3, 0),
            end: Alignment(-1 + _c.value * 3, 0),
            colors: [p.surfaceAlt, p.surface, p.surfaceAlt],
          ),
        ),
      ),
    );
  }
}

/// Mensaje para lista vacía o error.
class StatusView extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const StatusView({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 36, 32, 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: .5, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, v, c) => Transform.scale(scale: v, child: c),
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: p.surfaceAlt, shape: BoxShape.circle),
            child: Icon(icon, size: 42, color: Palette.accent),
          ),
        ),
        const SizedBox(height: 22),
        Text(title, textAlign: TextAlign.center, style: serif(24, color: p.ink)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: TextStyle(color: p.muted, height: 1.45)),
        if (actionLabel != null) ...[
          const SizedBox(height: 22),
          SizedBox(
            width: 220,
            child: FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.refresh_rounded), label: Text(actionLabel!)),
          ),
        ],
      ]),
    );
  }
}

/// Avatar con iniciales.
class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  const Avatar({super.key, required this.initials, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [Palette.accent, Palette.gold], begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: Colors.white.withValues(alpha: .8), width: 2),
      ),
      child: Text(initials, style: serif(size * .38, color: Colors.white, weight: FontWeight.w700, spacing: 0)),
    );
  }
}

/// Mensaje flotante.
void showToast(BuildContext context, String message, {bool error = false, SnackBarAction? action}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    backgroundColor: error ? Palette.danger : null,
    content: Row(children: [
      Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
          color: error ? Colors.white : Palette.accent, size: 22),
      const SizedBox(width: 12),
      Expanded(child: Text(message, style: error ? const TextStyle(color: Colors.white, fontWeight: FontWeight.w600) : null)),
    ]),
    action: action,
    persist: false,
    duration: Duration(seconds: action != null ? 6 : 2),
  ));
}

/// Título de sección.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  final VoidCallback? onTrailing;
  const SectionTitle(this.title, {super.key, this.trailing, this.onTrailing});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(title, style: serif(23, color: p.ink))),
        if (trailing != null)
          GestureDetector(
            onTap: onTrailing,
            child: Text(trailing!, style: TextStyle(color: onTrailing != null ? Palette.accent : p.muted, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
      ]),
    );
  }
}
