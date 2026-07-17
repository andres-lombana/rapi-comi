import 'package:flutter_test/flutter_test.dart';
import 'package:rapi_comi/data/app_store.dart';
import 'package:rapi_comi/data/product_seed_loader.dart';
import 'package:rapi_comi/domain/domain.dart';
import 'package:rapi_comi/features/planning/week_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the French starter product catalogue', () async {
    final products = await const ProductSeedLoader().load();
    expect(products.length, greaterThan(75));
    expect(
      products.any((product) => product.name == 'Filet de poulet'),
      isTrue,
    );
  });

  test('search and creation resolve canonical names and aliases', () {
    final store = AppStore();
    addTearDown(store.dispose);
    const chicken = Product(
      id: 'filet-poulet',
      name: 'Filet de poulet',
      aliases: ['filet poulet', 'blanc de poulet'],
      categoryId: 'meat',
      defaultUnit: MeasurementUnit.gram,
    );
    store.importProducts(const [chicken]);

    expect(store.searchProducts('FILET POULET'), [chicken]);
    expect(store.searchProducts('blanc poulet'), [chicken]);
    expect(store.ensureProduct('filet poulet'), same(chicken));
    expect(store.products, hasLength(1));
  });

  test('the planning week starts on Saturday', () {
    expect(startOfWeek(DateTime(2026, 7, 1)), DateTime(2026, 6, 27));
    expect(startOfWeek(DateTime(2026, 6, 27)), DateTime(2026, 6, 27));
  });

  test('a new plan replaces an occupied slot without duplicating it', () {
    final store = AppStore();
    addTearDown(store.dispose);
    final mondayLunch = MealSlot(
      date: DateTime(2026, 6, 29),
      time: MealTime.lunch,
    );
    final tuesdayLunch = MealSlot(
      date: DateTime(2026, 6, 30),
      time: MealTime.lunch,
    );

    store.savePlannedMeal(
      PlannedMeal(
        id: store.newPlannedMealId(),
        recipeIds: const ['r1'],
        slots: [mondayLunch, tuesdayLunch],
      ),
    );
    store.savePlannedMeal(
      PlannedMeal(
        id: store.newPlannedMealId(),
        recipeIds: const ['r2'],
        slots: [mondayLunch],
      ),
    );

    expect(store.plannedMeals, hasLength(2));
    expect(
      store.plannedMeals
          .singleWhere((plan) => plan.recipeIds.contains('r1'))
          .slots,
      [tuesdayLunch],
    );
  });

  test('deleting a recipe removes it from plans and deletes empty plans', () {
    final store = AppStore();
    addTearDown(store.dispose);
    final rice = Recipe(id: store.newRecipeId(), name: 'Riz');
    final chicken = Recipe(id: store.newRecipeId(), name: 'Poulet');
    store.saveRecipe(rice);
    store.saveRecipe(chicken);
    store.savePlannedMeal(
      PlannedMeal(
        id: store.newPlannedMealId(),
        recipeIds: [rice.id, chicken.id],
        slots: [MealSlot(date: DateTime(2026, 6, 29), time: MealTime.dinner)],
      ),
    );

    store.deleteRecipe(rice.id);
    expect(store.plannedMeals.single.recipeIds, [chicken.id]);

    store.deleteRecipe(chicken.id);
    expect(store.plannedMeals, isEmpty);
  });
}
