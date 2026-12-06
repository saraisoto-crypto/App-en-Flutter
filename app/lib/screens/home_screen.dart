import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

/// Catálogo: encabezado con foto, búsqueda, categorías, destacados y grilla de productos.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiService.instance;
  final _search = TextEditingController();
  Timer? _debounce;
  final _scroll = ScrollController();
  bool _scrolled = false;

  List<Product> _products = [];
  List<Product> _featured = [];
  InventoryStats? _stats;
  bool _loading = true;
  String? _error;
  String _category = 'Todos';
  String _sort = 'recent';

  static const _sorts = {
    'recent': ('Más recientes', Icons.schedule_rounded),
    'name': ('Nombre (A–Z)', Icons.sort_by_alpha_rounded),
    'price': ('Mayor precio', Icons.payments_outlined),
    'stock': ('Mayor stock', Icons.inventory_2_outlined),
  };

  @override
  void initState() {
    super.initState();
    _load();
    _api.dataVersion.addListener(_onData);
    _scroll.addListener(() {
      final s = _scroll.offset > _Header.height(context) - 60;
      if (s != _scrolled) setState(() => _scrolled = s);
    });
  }

  @override
  void dispose() {
    _api.dataVersion.removeListener(_onData);
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onData() => _load(silent: true);

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final r = await Future.wait([
        _api.getProducts(search: _search.text, category: _category, sort: _sort),
        _api.getProducts(favorites: true),
        _api.getStats(),
      ]);
      if (!mounted) return;
      setState(() {
        _products = r[0] as List<Product>;
        _featured = r[1] as List<Product>;
        _stats = r[2] as InventoryStats;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _load(silent: true));
    setState(() {});
  }

  void _pickCategory(String c) {
    HapticFeedback.selectionClick();
    setState(() => _category = c);
    _load(silent: true);
  }

  Future<void> _openSort() async {
    final v = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        final p = Palette.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Text('Ordenar por', style: serif(24, color: p.ink)),
                ),
                for (final e in _sorts.entries)
                  ListTile(
                    onTap: () => Navigator.pop(ctx, e.key),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    tileColor: e.key == _sort ? Palette.accent.withValues(alpha: .1) : null,
                    leading: Icon(e.value.$2, color: e.key == _sort ? Palette.accent : p.muted),
                    title: Text(
                      e.value.$1,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.ink),
                    ),
                    trailing: e.key == _sort ? const Icon(Icons.check_rounded, color: Palette.accent) : null,
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (v != null && v != _sort) {
      setState(() => _sort = v);
      _load(silent: true);
    }
  }

  bool get _showFeatured => _category == 'Todos' && _search.text.isEmpty && _featured.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _scrolled && !p.isDark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            RefreshIndicator(
              color: Palette.accent,
              edgeOffset: 40,
              onRefresh: () => _load(silent: true),
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                slivers: [
                  // Encabezado con la barra de búsqueda montada sobre su borde inferior
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: _Header.height(context) + 34,
                      child: Stack(
                        children: [
                          Positioned(top: 0, left: 0, right: 0, child: _Header(stats: _stats)),
                          Positioned(left: 0, right: 0, bottom: 0, child: _searchBar(p)),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: _categories(p)),
                  if (_showFeatured && !_loading && _error == null) ...[
                    SliverToBoxAdapter(child: SectionTitle('Destacados', trailing: '${_featured.length} favoritos')),
                    SliverToBoxAdapter(child: _featuredCarousel()),
                  ],
                  ..._body(p),
                  const SliverToBoxAdapter(child: SizedBox(height: 130)),
                ],
              ),
            ),
            // Fondo bajo la barra de estado cuando el encabezado ya salió de pantalla
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _scrolled ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(height: MediaQuery.paddingOf(context).top, color: p.bg),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchBar(Palette p) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .1), blurRadius: 30, offset: const Offset(0, 12))],
        ),
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar en tu vitrina…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  fillColor: Colors.transparent,
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            _onSearch('');
                          },
                        ),
                ),
              ),
            ),
            Pressable(
              onTap: _openSort,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(17)),
                child: Icon(Icons.tune_rounded, color: p.bg),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categories(Palette p) {
    final cats = ['Todos', ...CategoryStyle.names];
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: SizedBox(
        height: 98,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: cats.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) {
            final c = cats[i];
            final selected = c == _category;
            final style = c == 'Todos' ? null : CategoryStyle.of(c);
            return Pressable(
              onTap: () => _pickCategory(c),
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: selected ? p.ink : (style?.tint(context) ?? p.surface),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: selected ? p.ink : p.line),
                    ),
                    child: Icon(style?.icon ?? Icons.apps_rounded, color: selected ? p.bg : (style?.strong ?? p.ink), size: 26),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    c,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? p.ink : p.muted,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _featuredCarousel() {
    return SizedBox(
      height: 236,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _featured.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, i) => _FeaturedCard(product: _featured[i]),
      ),
    );
  }

  List<Widget> _body(Palette p) {
    if (_loading) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: .72,
            children: List.generate(6, (_) => const Skeleton(radius: 28)),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverToBoxAdapter(
          child: StatusView(
            icon: Icons.cloud_off_rounded,
            title: 'Sin conexión',
            message: _error!,
            actionLabel: 'Reintentar',
            onAction: _load,
          ),
        ),
      ];
    }
    final title = _search.text.isNotEmpty
        ? 'Resultados'
        : _category == 'Todos'
        ? 'Todo el catálogo'
        : _category;
    return [
      SliverToBoxAdapter(
        child: SectionTitle(title, trailing: '${_products.length} · ${_sorts[_sort]!.$1}', onTrailing: _openSort),
      ),
      if (_products.isEmpty)
        SliverToBoxAdapter(
          child: StatusView(
            icon: _search.text.isNotEmpty ? Icons.search_off_rounded : Icons.inventory_2_outlined,
            title: _search.text.isNotEmpty ? 'Sin resultados' : 'Aún no hay productos',
            message: _search.text.isNotEmpty
                ? 'No encontramos nada para “${_search.text}”.'
                : 'Toca el botón + para agregar tu primer producto.',
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: .72,
            ),
            itemCount: _products.length,
            itemBuilder: (_, i) => _Appear(
              index: i,
              child: ProductCard(key: ValueKey(_products[i].id), product: _products[i]),
            ),
          ),
        ),
    ];
  }
}

// ================= Encabezado con foto =================

class _Header extends StatelessWidget {
  final InventoryStats? stats;
  const _Header({required this.stats});

  static double height(BuildContext context) => 330 + MediaQuery.paddingOf(context).top;

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12
        ? 'Buenos días'
        : h < 19
        ? 'Buenas tardes'
        : 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final isDark = Palette.of(context).isDark;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(38)),
      child: SizedBox(
        height: height(context),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/header.jpg', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xAA0F0E0D), Color(0x660F0E0D), Color(0xEE0F0E0D)],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 10, 20, 52),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<AppUser?>(
                    valueListenable: ApiService.instance.user,
                    builder: (_, u, _) => Row(
                      children: [
                        Avatar(initials: u?.initials ?? '?', size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_greeting, style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 13)),
                              Text(
                                u?.firstName ?? '',
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        RoundButton(
                          icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          glass: true,
                          tooltip: 'Cambiar tema',
                          onTap: () => themeMode.value = isDark ? ThemeMode.light : ThemeMode.dark,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Valor de tu inventario',
                    style: TextStyle(color: Colors.white.withValues(alpha: .7), fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: stats?.inventoryValue ?? 0),
                    duration: const Duration(milliseconds: 1400),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        money(v),
                        style: serif(44, color: Colors.white, weight: FontWeight.w500, spacing: -1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _Pill(icon: Icons.inventory_2_outlined, value: stats?.total, label: 'productos'),
                      const SizedBox(width: 8),
                      _Pill(icon: Icons.layers_outlined, value: stats?.units, label: 'unidades'),
                      const SizedBox(width: 8),
                      _Pill(
                        icon: Icons.warning_amber_rounded,
                        value: stats == null ? null : stats!.lowStock + stats!.outOfStock,
                        label: 'alertas',
                        highlight: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final int? value;
  final String label;
  final bool highlight;
  const _Pill({required this.icon, required this.value, required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Glass(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: highlight && (value ?? 0) > 0 ? Palette.gold : Colors.white),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: value == null ? '–' : '$value',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                      ),
                      TextSpan(
                        text: ' $label',
                        style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 12),
                      ),
                    ],
                  ),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= Tarjeta destacada =================

class _FeaturedCard extends StatelessWidget {
  final Product product;
  const _FeaturedCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(product.category);
    final tag = 'feat-${product.id}';
    return Pressable(
      onTap: () => openDetail(context, product, tag),
      onLongPress: () => showProductActions(context, product),
      child: Container(
        width: 300,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [style.strong, Color.lerp(style.strong, Colors.black, .45)!],
          ),
          boxShadow: [BoxShadow(color: style.strong.withValues(alpha: .35), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              bottom: -30,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .1)),
              ),
            ),
            Positioned(
              right: 6,
              top: 18,
              bottom: 18,
              width: 150,
              child: Hero(
                tag: tag,
                child: ProductImage(path: product.image, category: product.category),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        product.category.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      product.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: serif(22, color: Colors.white, height: 1.05),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      money(product.price),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aparición escalonada de la grilla.
class _Appear extends StatelessWidget {
  final int index;
  final Widget child;
  const _Appear({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index.clamp(0, 8) * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 40 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}
