import 'package:flutter_test/flutter_test.dart';
import 'package:stockflow/models/product.dart';
import 'package:stockflow/theme.dart';

void main() {
  test('Product se convierte desde y hacia JSON', () {
    final p = Product.fromJson({
      'id': '1',
      'name': 'Air Jordan',
      'category': 'Moda',
      'price': 749,
      'stock': 3,
      'image': '/images/air-jordan-1.webp',
      'favorite': true,
    });
    expect(p.price, 749.0);
    expect(p.level, StockLevel.low);
    expect(p.toJson()['image'], '/images/air-jordan-1.webp');
    expect(p.totalValue, 2247.0);
  });

  test('Iniciales del usuario', () {
    const u = AppUser(id: '1', name: 'Sarai Soto', email: 'a@b.pe');
    expect(u.initials, 'SS');
    expect(u.firstName, 'Sarai');
  });

  test('Formato de moneda en soles', () {
    expect(money(1234.5), 'S/ 1,234.50');
    expect(moneyShort(75320), 'S/ 75.3 mil');
  });
}
