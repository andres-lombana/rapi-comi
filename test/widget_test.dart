import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapi_comi/data/app_store.dart';
import 'package:rapi_comi/domain/domain.dart';
import 'package:rapi_comi/main.dart';

void main() {
  testWidgets('navigates between the main sections', (tester) async {
    await tester.pumpWidget(const RapiComiApp());

    expect(find.text('Planifier'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Courses'));
    await tester.pump();

    expect(find.text('La liste de courses est vide.'), findsOneWidget);
  });

  testWidgets('creates, edits and deletes a recipe', (tester) async {
    final store = AppStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(RapiComiApp(store: store));

    await tester.tap(find.text('Recettes'));
    await tester.pump();
    await tester.tap(find.byTooltip('Ajouter une recette'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nom'),
      'Riz coloré',
    );
    await tester.tap(find.text('Ajouter'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Produit'),
      'Carottes',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantité'), '2');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Riz coloré'), findsOneWidget);
    expect(store.recipes.single.ingredients, hasLength(1));
    expect(store.products.single.name, 'Carottes');

    await tester.tap(find.byTooltip('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nom'),
      'Riz aux carottes',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Riz aux carottes'), findsOneWidget);
    await tester.tap(find.byTooltip('Supprimer'));
    await tester.pump();
    expect(find.text('Aucune recette pour le moment.'), findsOneWidget);
  });

  testWidgets('plans multiple recipes directly, then generates shopping list', (
    tester,
  ) async {
    final store = AppStore();
    addTearDown(store.dispose);
    final carrots = store.ensureProduct('Carottes');
    final recipe = Recipe(
      id: store.newRecipeId(),
      name: 'Carottes rôties',
      ingredients: [
        RecipeIngredient(
          productId: carrots.id,
          quantity: const Quantity(500, MeasurementUnit.gram),
        ),
      ],
    );
    store.saveRecipe(recipe);
    await tester.pumpWidget(RapiComiApp(store: store));

    await tester.tap(find.byTooltip('Planifier des recettes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carottes rôties'));
    await tester.tap(find.text('Samedi — déjeuner'));
    await tester.tap(find.text('Samedi — dîner'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Carottes rôties'), findsNWidgets(2));

    await tester.tap(find.text('Courses'));
    await tester.pump();
    expect(find.text('Carottes'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);
  });

  testWidgets('edits a catalogue product and its aliases', (tester) async {
    final store = AppStore();
    addTearDown(store.dispose);
    store.importProducts(const [
      Product(
        id: 'filet-poulet',
        name: 'Filet de poulet',
        aliases: ['filet poulet'],
        categoryId: 'meat',
        defaultUnit: MeasurementUnit.gram,
      ),
    ]);
    await tester.pumpWidget(RapiComiApp(store: store));

    await tester.tap(find.text('Produits'));
    await tester.pump();
    expect(find.text('Filet de poulet'), findsOneWidget);
    await tester.tap(find.text('Filet de poulet'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Alias séparés par des virgules'),
      'filet poulet, blanc de poulet',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(store.productById('filet-poulet')!.aliases, hasLength(2));
    expect(store.searchProducts('blanc poulet'), hasLength(1));
  });

  testWidgets('suggests a canonical product while typing an alias', (
    tester,
  ) async {
    final store = AppStore();
    addTearDown(store.dispose);
    store.importProducts(const [
      Product(
        id: 'filet-poulet',
        name: 'Filet de poulet',
        aliases: ['filet poulet'],
        categoryId: 'meat',
        defaultUnit: MeasurementUnit.gram,
      ),
    ]);
    await tester.pumpWidget(RapiComiApp(store: store));
    await tester.tap(find.text('Recettes'));
    await tester.pump();
    await tester.tap(find.byTooltip('Ajouter une recette'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nom'),
      'Poulet test',
    );
    await tester.tap(find.text('Ajouter'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Produit'),
      'filet poulet',
    );
    await tester.pump();

    expect(find.text('Filet de poulet'), findsOneWidget);
    await tester.tap(find.text('Filet de poulet'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(store.recipes.single.ingredients.single.productId, 'filet-poulet');
    expect(store.products, hasLength(1));
  });
}
