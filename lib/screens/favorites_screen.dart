import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

/// Productos marcados como favoritos.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _api = ApiService.instance;
  List<Product>? _items;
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
      final r = await _api.getProducts(favorites: true, sort: 'name');
      if (mounted) {
        setState(() {
          _items = r;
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
    final items = _items;
    return Scaffold(
      body: RefreshIndicator(
        color: Palette.accent,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 18),
              sliver: SliverToBoxAdapter(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Favoritos', style: serif(38, color: p.ink, weight: FontWeight.w500, spacing: -1.2)),
                  Text(items == null ? 'Cargando…' : '${items.length} productos que destacas',
                      style: TextStyle(color: p.muted, fontSize: 15)),
                ]),
              ),
            ),
            if (_error != null && items == null)
              SliverToBoxAdapter(
                child: StatusView(icon: Icons.cloud_off_rounded, title: 'Sin conexión', message: _error!, actionLabel: 'Reintentar', onAction: _load),
              )
            else if (items == null)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: .72,
                  children: List.generate(4, (_) => const Skeleton(radius: 28)),
                ),
              )
            else if (items.isEmpty)
              const SliverToBoxAdapter(
                child: StatusView(
                  icon: Icons.favorite_border_rounded,
                  title: 'Sin favoritos aún',
                  message: 'Toca el corazón de un producto para guardarlo aquí.',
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
                  itemCount: items.length,
                  itemBuilder: (_, i) => ProductCard(key: ValueKey(items[i].id), product: items[i], heroPrefix: 'fav'),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 130)),
          ],
        ),
      ),
    );
  }
}
