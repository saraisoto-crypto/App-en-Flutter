/// Producto del inventario.
class Product {
  final String? id;
  final String name;
  final String category;
  final double price;
  final int stock;
  final String description;
  final String image; // ruta (/images/..., /uploads/...) o URL completa
  final bool favorite;
  final String? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Product({
    this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    this.description = '',
    this.image = '',
    this.favorite = false,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String?,
        name: json['name'] as String,
        category: json['category'] as String,
        price: (json['price'] as num).toDouble(),
        stock: (json['stock'] as num).toInt(),
        description: (json['description'] ?? '') as String,
        image: (json['image'] ?? '') as String,
        favorite: (json['favorite'] ?? false) as bool,
        createdBy: json['createdBy'] as String?,
        createdAt: DateTime.tryParse(json['createdAt'] ?? ''),
        updatedAt: DateTime.tryParse(json['updatedAt'] ?? ''),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category,
        'price': price,
        'stock': stock,
        'description': description,
        'image': image,
        'favorite': favorite,
      };

  Product copyWith({String? name, String? category, double? price, int? stock, String? description, String? image, bool? favorite}) =>
      Product(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        price: price ?? this.price,
        stock: stock ?? this.stock,
        description: description ?? this.description,
        image: image ?? this.image,
        favorite: favorite ?? this.favorite,
        createdBy: createdBy,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  double get totalValue => price * stock;

  StockLevel get level => stock == 0
      ? StockLevel.out
      : stock <= 5
          ? StockLevel.low
          : StockLevel.ok;
}

enum StockLevel { ok, low, out }

/// Usuario autenticado.
class AppUser {
  final String id;
  final String name;
  final String email;
  final DateTime? createdAt;

  const AppUser({required this.id, required this.name, required this.email, this.createdAt});

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        name: j['name'] as String,
        email: j['email'] as String,
        createdAt: DateTime.tryParse(j['createdAt'] ?? ''),
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email, 'createdAt': createdAt?.toIso8601String()};

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts[1][0] : '')).toUpperCase();
  }
}

class CategoryStat {
  final int count, units;
  final double value;
  const CategoryStat(this.count, this.units, this.value);
}

/// Estadísticas que devuelve GET /api/stats
class InventoryStats {
  final int total, units, inStock, lowStock, outOfStock, favorites;
  final double inventoryValue;
  final Map<String, CategoryStat> byCategory;
  final List<Product> top;

  const InventoryStats({
    required this.total,
    required this.units,
    required this.inventoryValue,
    required this.inStock,
    required this.lowStock,
    required this.outOfStock,
    required this.favorites,
    required this.byCategory,
    required this.top,
  });

  factory InventoryStats.fromJson(Map<String, dynamic> j) => InventoryStats(
        total: j['total'] as int,
        units: j['units'] as int,
        inventoryValue: (j['inventoryValue'] as num).toDouble(),
        inStock: j['inStock'] as int,
        lowStock: j['lowStock'] as int,
        outOfStock: j['outOfStock'] as int,
        favorites: j['favorites'] as int,
        byCategory: (j['byCategory'] as Map<String, dynamic>).map((k, v) => MapEntry(
              k,
              CategoryStat((v['count'] as num).toInt(), (v['units'] as num).toInt(), (v['value'] as num).toDouble()),
            )),
        top: (j['top'] as List).map((e) => Product.fromJson(e)).toList(),
      );
}
