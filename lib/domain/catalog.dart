import 'quantity.dart';

class ProductCategory {
  const ProductCategory({required this.id, required this.name});

  final String id;
  final String name;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.categoryId,
    this.aliases = const [],
    this.defaultUnit = MeasurementUnit.piece,
    this.keptInStock = false,
  });

  final String id;
  final String name;
  final String categoryId;
  final List<String> aliases;
  final MeasurementUnit defaultUnit;

  /// Products normally available at home are omitted from generated lists.
  final bool keptInStock;

  Product copyWith({
    String? name,
    String? categoryId,
    List<String>? aliases,
    MeasurementUnit? defaultUnit,
    bool? keptInStock,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      aliases: aliases ?? this.aliases,
      defaultUnit: defaultUnit ?? this.defaultUnit,
      keptInStock: keptInStock ?? this.keptInStock,
    );
  }
}

String normalizeProductName(String value) {
  const accents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'á': 'a',
    'ã': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'í': 'i',
    'ô': 'o',
    'ö': 'o',
    'ó': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ú': 'u',
    'ÿ': 'y',
    'œ': 'oe',
  };
  var normalized = value.toLowerCase().trim();
  for (final entry in accents.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  normalized = normalized.replaceAll(RegExp(r"['’\-]"), ' ');
  final ignored = {'de', 'du', 'des', 'd', 'le', 'la', 'les'};
  final words =
      normalized
          .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty && !ignored.contains(word))
          .toList()
        ..sort();
  return words.join(' ');
}

bool productMatches(Product product, String query) {
  final normalized = normalizeProductName(query);
  if (normalized.isEmpty) return false;
  return [product.name, ...product.aliases].any((candidate) {
    final value = normalizeProductName(candidate);
    return value == normalized || value.contains(normalized);
  });
}
