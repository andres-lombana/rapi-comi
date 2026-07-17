import 'package:flutter_test/flutter_test.dart';
import 'package:rapi_comi/domain/domain.dart';

void main() {
  const chicken = Product(id: 'chicken', name: 'Poulet', categoryId: 'meat');
  const carrots = Product(
    id: 'carrots',
    name: 'Carottes',
    categoryId: 'vegetables',
  );
  const rice = Product(
    id: 'rice',
    name: 'Riz',
    categoryId: 'groceries',
    keptInStock: true,
  );
  const dishSoap = Product(
    id: 'dish-soap',
    name: 'Liquide vaisselle',
    categoryId: 'cleaning',
  );

  final products = {
    for (final product in [chicken, carrots, rice, dishSoap])
      product.id: product,
  };

  test('one cooking batch used for two slots is counted once', () {
    const recipes = {
      'chicken-recipe': Recipe(
        id: 'chicken-recipe',
        name: 'Poulet rôti',
        ingredients: [
          RecipeIngredient(
            productId: 'chicken',
            quantity: Quantity(1, MeasurementUnit.kilogram),
          ),
          RecipeIngredient(productId: 'carrots'),
        ],
      ),
      'rice-recipe': Recipe(
        id: 'rice-recipe',
        name: 'Riz nature',
        ingredients: [
          RecipeIngredient(
            productId: 'rice',
            quantity: Quantity(300, MeasurementUnit.gram),
          ),
        ],
      ),
    };
    final plan = [
      PlannedMeal(
        id: 'batch',
        recipeIds: const ['chicken-recipe', 'rice-recipe'],
        slots: [
          MealSlot(date: DateTime(2026, 6, 30), time: MealTime.dinner),
          MealSlot(date: DateTime(2026, 7, 1), time: MealTime.dinner),
        ],
      ),
    ];

    final list = const ShoppingListBuilder().build(
      plannedMeals: plan,
      recipes: recipes,
      products: products,
    );

    expect(list.map((item) => item.product.name), ['Poulet', 'Carottes']);
    expect(list.first.quantity?.amount, 1000);
    expect(list.first.quantity?.unit, MeasurementUnit.gram);
    expect(list.last.quantity, isNull);
    expect(list.last.quantityIncomplete, isTrue);
  });

  test('compatible units are combined across separate cooking batches', () {
    const recipe = Recipe(
      id: 'carrots-recipe',
      name: 'Carottes',
      ingredients: [
        RecipeIngredient(
          productId: 'carrots',
          quantity: Quantity(0.5, MeasurementUnit.kilogram),
        ),
      ],
    );
    final list = const ShoppingListBuilder().build(
      plannedMeals: [
        PlannedMeal(
          id: 'one',
          recipeIds: const ['carrots-recipe'],
          slots: [MealSlot(date: DateTime(2026, 7, 1), time: MealTime.lunch)],
        ),
        PlannedMeal(
          id: 'two',
          recipeIds: const ['carrots-recipe'],
          slots: [MealSlot(date: DateTime(2026, 7, 3), time: MealTime.lunch)],
        ),
      ],
      recipes: const {'carrots-recipe': recipe},
      products: products,
    );

    expect(list.single.quantity?.amount, 1000);
    expect(list.single.quantity?.unit, MeasurementUnit.gram);
  });

  test('non-food products can be added manually', () {
    final list = const ShoppingListBuilder().build(
      plannedMeals: const [],
      recipes: const {},
      products: products,
      manualItems: const [ManualShoppingItem(productId: 'dish-soap')],
    );

    expect(list.single.product, same(dishSoap));
    expect(list.single.quantityIncomplete, isTrue);
  });
}
