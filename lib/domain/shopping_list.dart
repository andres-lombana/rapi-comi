import 'catalog.dart';
import 'planning.dart';
import 'quantity.dart';
import 'recipe.dart';

class ManualShoppingItem {
  const ManualShoppingItem({required this.productId, this.quantity});

  final String productId;
  final Quantity? quantity;
}

class ShoppingRequirement {
  const ShoppingRequirement({
    required this.product,
    required this.quantity,
    required this.quantityIncomplete,
  });

  final Product product;
  final Quantity? quantity;

  /// True when at least one source mentioned the product without a quantity.
  final bool quantityIncomplete;
}

class ShoppingListBuilder {
  const ShoppingListBuilder();

  List<ShoppingRequirement> build({
    required Iterable<PlannedMeal> plannedMeals,
    required Map<String, Recipe> recipes,
    required Map<String, Product> products,
    Iterable<ManualShoppingItem> manualItems = const [],
  }) {
    final totals = <String, _RequirementTotal>{};

    void add(
      String productId,
      Quantity? quantity, {
      bool includeStocked = false,
    }) {
      final product = products[productId];
      if (product == null) {
        throw StateError('Unknown product: $productId');
      }
      if (product.keptInStock && !includeStocked) return;

      final total = totals.putIfAbsent(productId, _RequirementTotal.new);
      total.add(quantity);
    }

    for (final plannedMeal in plannedMeals) {
      // Slots intentionally do not affect quantities: this is one cooking batch.
      for (final recipeId in plannedMeal.recipeIds) {
        final recipe = recipes[recipeId];
        if (recipe == null) throw StateError('Unknown recipe: $recipeId');
        for (final ingredient in recipe.ingredients) {
          add(ingredient.productId, ingredient.quantity);
        }
      }
    }

    for (final item in manualItems) {
      add(item.productId, item.quantity, includeStocked: true);
    }

    final result = totals.entries.map((entry) {
      final total = entry.value;
      return ShoppingRequirement(
        product: products[entry.key]!,
        quantity: total.quantity,
        quantityIncomplete: total.quantityIncomplete,
      );
    }).toList();

    result.sort((a, b) {
      final category = a.product.categoryId.compareTo(b.product.categoryId);
      return category != 0
          ? category
          : a.product.name.compareTo(b.product.name);
    });
    return result;
  }
}

class _RequirementTotal {
  Quantity? quantity;
  bool quantityIncomplete = false;

  void add(Quantity? added) {
    if (added == null) {
      quantityIncomplete = true;
      return;
    }

    final normalized = added.normalized();
    if (quantity == null) {
      quantity = normalized;
      return;
    }
    if (quantity!.unit.dimension != normalized.unit.dimension) {
      throw StateError('A product cannot use incompatible measurement units.');
    }
    quantity = Quantity(quantity!.amount + normalized.amount, quantity!.unit);
  }
}
