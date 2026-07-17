import 'package:flutter/foundation.dart';

import '../domain/domain.dart';

class AppStore extends ChangeNotifier {
  final Map<String, Product> _products = {};
  final Map<String, Recipe> _recipes = {};
  final Map<String, PlannedMeal> _plannedMeals = {};
  final List<ManualShoppingItem> _manualItems = [];
  final Set<String> _checkedProductIds = {};
  var _nextId = 0;

  List<Product> get products {
    final result = _products.values.toList();
    result.sort((a, b) => a.name.compareTo(b.name));
    return List.unmodifiable(result);
  }

  Map<String, Product> get productMap => Map.unmodifiable(_products);

  List<Recipe> get recipes {
    final result = _recipes.values.toList();
    result.sort((a, b) => a.name.compareTo(b.name));
    return List.unmodifiable(result);
  }

  Product? productById(String id) => _products[id];
  Map<String, Recipe> get recipeMap => Map.unmodifiable(_recipes);

  List<PlannedMeal> get plannedMeals => List.unmodifiable(_plannedMeals.values);
  List<ManualShoppingItem> get manualItems => List.unmodifiable(_manualItems);

  Product ensureProduct(String name, {String categoryId = 'food'}) {
    final normalizedName = name.trim();
    final exactKey = normalizeProductName(normalizedName);
    final existing = _products.values.where((product) {
      return [
        product.name,
        ...product.aliases,
      ].any((candidate) => normalizeProductName(candidate) == exactKey);
    });
    if (existing.isNotEmpty) return existing.first;

    final product = Product(
      id: _newId('product'),
      name: normalizedName,
      categoryId: categoryId,
    );
    _products[product.id] = product;
    return product;
  }

  void importProducts(Iterable<Product> products) {
    var changed = false;
    for (final product in products) {
      if (_products.containsKey(product.id)) continue;
      _products[product.id] = product;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void saveProduct(Product product) {
    _products[product.id] = product;
    notifyListeners();
  }

  String newProductId() => _newId('product');

  List<Product> searchProducts(String query, {int limit = 8}) {
    final normalized = normalizeProductName(query);
    if (normalized.isEmpty) return const [];
    final matches = products
        .where((product) => productMatches(product, query))
        .toList();
    matches.sort((a, b) {
      final aExact = normalizeProductName(a.name) == normalized ? 0 : 1;
      final bExact = normalizeProductName(b.name) == normalized ? 0 : 1;
      final exact = aExact.compareTo(bExact);
      return exact != 0 ? exact : a.name.compareTo(b.name);
    });
    return matches.take(limit).toList();
  }

  void saveRecipe(Recipe recipe) {
    _recipes[recipe.id] = recipe;
    notifyListeners();
  }

  void deleteRecipe(String id) {
    if (_recipes.remove(id) == null) return;

    for (final plan in _plannedMeals.values.toList()) {
      if (!plan.recipeIds.contains(id)) continue;
      final remaining = plan.recipeIds
          .where((recipeId) => recipeId != id)
          .toList();
      if (remaining.isEmpty) {
        _plannedMeals.remove(plan.id);
      } else {
        _plannedMeals[plan.id] = PlannedMeal(
          id: plan.id,
          recipeIds: remaining,
          slots: plan.slots,
        );
      }
    }
    notifyListeners();
  }

  String newRecipeId() => _newId('recipe');

  void savePlannedMeal(PlannedMeal plannedMeal) {
    // A lunch or dinner slot can belong to only one cooking batch.
    for (final existing in _plannedMeals.values.toList()) {
      if (existing.id == plannedMeal.id) continue;
      final remaining = existing.slots
          .where(
            (slot) => !plannedMeal.slots.any((other) => _sameSlot(slot, other)),
          )
          .toList();
      if (remaining.isEmpty) {
        _plannedMeals.remove(existing.id);
      } else if (remaining.length != existing.slots.length) {
        _plannedMeals[existing.id] = PlannedMeal(
          id: existing.id,
          recipeIds: existing.recipeIds,
          slots: remaining,
        );
      }
    }
    _plannedMeals[plannedMeal.id] = plannedMeal;
    notifyListeners();
  }

  void deletePlannedMeal(String id) {
    if (_plannedMeals.remove(id) != null) notifyListeners();
  }

  String newPlannedMealId() => _newId('plan');

  void addManualItem(String productName, {String categoryId = 'other'}) {
    final product = ensureProduct(productName, categoryId: categoryId);
    if (_manualItems.any((item) => item.productId == product.id)) return;
    _manualItems.add(ManualShoppingItem(productId: product.id));
    notifyListeners();
  }

  void removeManualItem(String productId) {
    _manualItems.removeWhere((item) => item.productId == productId);
    _checkedProductIds.remove(productId);
    notifyListeners();
  }

  bool isProductChecked(String productId) =>
      _checkedProductIds.contains(productId);

  void setProductChecked(String productId, bool checked) {
    checked
        ? _checkedProductIds.add(productId)
        : _checkedProductIds.remove(productId);
    notifyListeners();
  }

  String _newId(String prefix) => '$prefix-${++_nextId}';

  bool _sameSlot(MealSlot first, MealSlot second) {
    return first.time == second.time &&
        first.date.year == second.date.year &&
        first.date.month == second.date.month &&
        first.date.day == second.date.day;
  }
}
