import 'quantity.dart';

class RecipeIngredient {
  const RecipeIngredient({required this.productId, this.quantity, this.note});

  final String productId;

  /// May be absent when the ingredient is only a reminder.
  final Quantity? quantity;
  final String? note;
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    this.ingredients = const [],
    this.instructions,
    this.sourceUrl,
    this.thumbnailUrl,
    this.variantOfRecipeId,
  });

  final String id;
  final String name;
  final List<RecipeIngredient> ingredients;
  final String? instructions;
  final Uri? sourceUrl;
  final Uri? thumbnailUrl;

  /// Links variants such as plain and carrot-flavoured rice.
  final String? variantOfRecipeId;
}
