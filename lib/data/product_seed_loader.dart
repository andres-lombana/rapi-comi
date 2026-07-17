import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/domain.dart';

class ProductSeedLoader {
  const ProductSeedLoader();

  Future<List<Product>> load() async {
    final source = await rootBundle.loadString('assets/data/products_fr.json');
    final rows = jsonDecode(source) as List<dynamic>;
    return rows.map((row) {
      final json = row as Map<String, dynamic>;
      return Product(
        id: json['id'] as String,
        name: json['name'] as String,
        aliases: (json['aliases'] as List<dynamic>? ?? const []).cast<String>(),
        categoryId: json['category'] as String,
        defaultUnit: MeasurementUnit.values.byName(
          json['defaultUnit'] as String? ?? 'piece',
        ),
        keptInStock: json['keptInStock'] as bool? ?? false,
      );
    }).toList();
  }
}
