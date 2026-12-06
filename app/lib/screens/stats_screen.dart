import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

/// Resumen del inventario: valor total, estado del stock (dona), valor por categoría y top 5.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _api = ApiService.instance;
  InventoryStats? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _api.dataVersion.addListener(_load);
  }

  @override
  void dispose() {
    _api.dataVersion.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await _api.getStats();
      if (mounted) {
        setState(() {
          _stats = s;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final s = _stats;
    return Scaffold(
      body: RefreshIndicator(
        color: Palette.accent,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 130),
          children: [
            Text('Resumen', style: serif(38, color: p.ink, weight: FontWeight.w500, spacing: -1.2)),
            Text('Así va tu inventario hoy', style: TextStyle(color: p.muted, fontSize: 15)),
            const SizedBox(height: 22),
            if (_error != null && s == null)
              StatusView(icon: Icons.cloud_off_rounded, title: 'Sin conexión', message: _error!, actionLabel: 'Reintentar', onAction: _load)
            else if (s == null)
              ...[220.0, 260.0, 300.0].map((h) => Padding(padding: const EdgeInsets.only(bottom: 16), child: Skeleton(height: h, radius: 30)))
            else ...[
              _valueCard(p, s),
              const SizedBox(height: 16),
              _stockCard(p, s),
              const SizedBox(height: 16),
              _categoryCard(p, s),
              const SizedBox(height: 16),
              _topCard(p, s),
            ],
          ],
        ),
      ),
    );
  }

  Widget _valueCard(Palette p, InventoryStats s) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F3D34), Color(0xFF0F1F1A)],
        ),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -40,
          top: -40,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Palette.gold.withValues(alpha: .12)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.account_balance_wallet_outlined, color: Palette.gold, size: 20),
            const SizedBox(width: 8),
            Text('Valor total del inventario', style: TextStyle(color: Colors.white.withValues(alpha: .75), fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: s.inventoryValue),
            duration: const Duration(milliseconds: 1300),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(money(v), style: serif(42, color: Colors.white, weight: FontWeight.w500, spacing: -1.4)),
            ),
          ),
          const SizedBox(height: 18),
          Row(children: [
            _mini('${s.total}', 'productos'),
            _mini('${s.units}', 'unidades'),
            _mini('${s.favorites}', 'favoritos'),
          ]),
        ]),
      ]),
    );
  }

  Widget _mini(String v, String l) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v, style: serif(24, color: Palette.gold, weight: FontWeight.w700)),
          Text(l, style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 12.5)),
        ]),
      );

  Widget _card(Palette p, String title, Widget child, {String? subtitle}) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(30)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: serif(22, color: p.ink)),
          if (subtitle != null) Text(subtitle, style: TextStyle(color: p.muted, fontSize: 13)),
          const SizedBox(height: 18),
          child,
        ]),
      );

  Widget _stockCard(Palette p, InventoryStats s) {
    final parts = [
      ('Disponible', s.inStock, Palette.success),
      ('Stock bajo', s.lowStock, Palette.warning),
      ('Agotado', s.outOfStock, Palette.danger),
    ];
    return _card(
      p,
      'Estado del stock',
      subtitle: 'Bajo = 5 unidades o menos',
      Row(children: [
        SizedBox(
          width: 140,
          height: 140,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (_, t, _) => CustomPaint(
              painter: _DonutPainter(parts.map((e) => (e.$2.toDouble(), e.$3)).toList(), t, p.surfaceAlt),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${s.total}', style: serif(30, color: p.ink, weight: FontWeight.w700)),
                  Text('productos', style: TextStyle(color: p.muted, fontSize: 11.5)),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 22),
        Expanded(
          child: Column(
            children: parts
                .map((e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        Container(width: 12, height: 12, decoration: BoxDecoration(color: e.$3, borderRadius: BorderRadius.circular(4))),
                        const SizedBox(width: 10),
                        Expanded(child: Text(e.$1, style: TextStyle(color: p.ink, fontWeight: FontWeight.w600))),
                        Text('${e.$2}', style: TextStyle(color: p.ink, fontWeight: FontWeight.w900, fontSize: 16)),
                      ]),
                    ))
                .toList(),
          ),
        ),
      ]),
    );
  }

  Widget _categoryCard(Palette p, InventoryStats s) {
    final entries = s.byCategory.entries.toList()..sort((a, b) => b.value.value.compareTo(a.value.value));
    final max = entries.isEmpty ? 1.0 : math.max(entries.first.value.value, 1.0);
    return _card(
      p,
      'Valor por categoría',
      Column(
        children: [
          for (final (i, e) in entries.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(CategoryStyle.of(e.key).icon, size: 18, color: CategoryStyle.of(e.key).strong),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${e.key}  ·  ${e.value.count}', style: TextStyle(color: p.ink, fontWeight: FontWeight.w700))),
                  Text(moneyShort(e.value.value), style: TextStyle(color: p.ink, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (_, c) => Stack(children: [
                    Container(height: 10, decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(6))),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: e.value.value / max),
                      duration: Duration(milliseconds: 700 + i * 120),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Container(
                        height: 10,
                        width: math.max(c.maxWidth * v, 6),
                        decoration: BoxDecoration(
                          color: CategoryStyle.of(e.key).strong,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _topCard(Palette p, InventoryStats s) {
    return _card(
      p,
      'Top 5 por valor',
      subtitle: 'Precio × unidades en stock',
      Column(
        children: [
          for (final (i, prod) in s.top.indexed)
            Pressable(
              onTap: () => openDetail(context, prod, 'top-${prod.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  SizedBox(
                    width: 22,
                    child: Text('${i + 1}', style: serif(18, color: i == 0 ? Palette.accent : p.muted, weight: FontWeight.w700)),
                  ),
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: CategoryStyle.of(prod.category).tint(context), borderRadius: BorderRadius.circular(18)),
                    child: Hero(tag: 'top-${prod.id}', child: ProductImage(path: prod.image, category: prod.category, iconSize: 22)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(prod.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, color: p.ink)),
                      Text('${prod.stock} × ${money(prod.price)}', style: TextStyle(color: p.muted, fontSize: 12.5)),
                    ]),
                  ),
                  Text(moneyShort(prod.totalValue), style: TextStyle(fontWeight: FontWeight.w900, color: p.ink)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

/// Gráfico de dona animado.
class _DonutPainter extends CustomPainter {
  final List<(double, Color)> parts;
  final double t;
  final Color track;
  _DonutPainter(this.parts, this.t, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, base);

    final total = parts.fold<double>(0, (s, e) => s + e.$1);
    if (total == 0) return;
    var start = -math.pi / 2;
    const gap = 0.06;
    for (final (v, c) in parts) {
      if (v == 0) continue;
      final sweep = (v / total) * math.pi * 2 * t;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = c;
      canvas.drawArc(arcRect, start + gap / 2, math.max(sweep - gap, 0.001), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t || old.parts != parts;
}
