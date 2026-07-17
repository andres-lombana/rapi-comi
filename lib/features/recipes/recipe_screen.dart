import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../domain/domain.dart';
import '../products/product_autocomplete.dart';

class RecipeScreen extends StatefulWidget {
  const RecipeScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  @override
  void initState() {
    super.initState();
    widget.store.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant RecipeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_refresh);
      widget.store.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _openEditor([Recipe? recipe]) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          RecipeEditorDialog(store: widget.store, recipe: recipe),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipes = widget.store.recipes;

    return Scaffold(
      body: recipes.isEmpty
          ? const Center(child: Text('Aucune recette pour le moment.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: recipes.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final recipe = recipes[index];
                return ListTile(
                  title: Text(recipe.name),
                  subtitle: Text(_ingredientSummary(recipe)),
                  onTap: () => _openEditor(recipe),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Modifier',
                        onPressed: () => _openEditor(recipe),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Supprimer',
                        onPressed: () => widget.store.deleteRecipe(recipe.id),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter une recette',
        onPressed: _openEditor,
        child: const Icon(Icons.add),
      ),
    );
  }

  String _ingredientSummary(Recipe recipe) {
    final count = recipe.ingredients.length;
    if (count == 0) return 'Aucun ingrédient';
    return count == 1 ? '1 ingrédient' : '$count ingrédients';
  }
}

class RecipeEditorDialog extends StatefulWidget {
  const RecipeEditorDialog({super.key, required this.store, this.recipe});

  final AppStore store;
  final Recipe? recipe;

  @override
  State<RecipeEditorDialog> createState() => _RecipeEditorDialogState();
}

class _RecipeEditorDialogState extends State<RecipeEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _instructionsController;
  late final TextEditingController _sourceController;
  final List<_IngredientDraft> _ingredients = [];

  @override
  void initState() {
    super.initState();
    final recipe = widget.recipe;
    _nameController = TextEditingController(text: recipe?.name);
    _instructionsController = TextEditingController(text: recipe?.instructions);
    _sourceController = TextEditingController(
      text: recipe?.sourceUrl?.toString(),
    );

    if (recipe != null) {
      for (final ingredient in recipe.ingredients) {
        _ingredients.add(
          _IngredientDraft.fromIngredient(
            ingredient,
            widget.store.productById(ingredient.productId)?.name ?? '',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _instructionsController.dispose();
    _sourceController.dispose();
    for (final ingredient in _ingredients) {
      ingredient.dispose();
    }
    super.dispose();
  }

  void _addIngredient() {
    setState(() => _ingredients.add(_IngredientDraft()));
  }

  void _removeIngredient(int index) {
    setState(() => _ingredients.removeAt(index).dispose());
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final ingredients = <RecipeIngredient>[];
    for (final draft in _ingredients) {
      final productName = draft.nameController.text.trim();
      if (productName.isEmpty) continue;
      final product = widget.store.ensureProduct(productName);
      final amountText = draft.amountController.text.trim().replaceAll(
        ',',
        '.',
      );
      final amount = amountText.isEmpty ? null : double.parse(amountText);
      ingredients.add(
        RecipeIngredient(
          productId: product.id,
          quantity: amount == null ? null : Quantity(amount, draft.unit),
        ),
      );
    }

    final sourceText = _sourceController.text.trim();
    final previous = widget.recipe;
    widget.store.saveRecipe(
      Recipe(
        id: previous?.id ?? widget.store.newRecipeId(),
        name: _nameController.text.trim(),
        ingredients: ingredients,
        instructions: _nullIfEmpty(_instructionsController.text),
        sourceUrl: sourceText.isEmpty ? null : Uri.tryParse(sourceText),
        thumbnailUrl: previous?.thumbnailUrl,
        variantOfRecipeId: previous?.variantOfRecipeId,
      ),
    );
    Navigator.of(context).pop();
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.recipe == null ? 'Nouvelle recette' : 'Modifier la recette',
      ),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Nom'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Le nom est obligatoire.'
                      : null,
                ),
                TextFormField(
                  controller: _instructionsController,
                  decoration: const InputDecoration(
                    labelText: 'Notes ou préparation',
                  ),
                  minLines: 2,
                  maxLines: 4,
                ),
                TextFormField(
                  controller: _sourceController,
                  decoration: const InputDecoration(
                    labelText: 'Lien (facultatif)',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Ingrédients',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _addIngredient,
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter'),
                    ),
                  ],
                ),
                for (var index = 0; index < _ingredients.length; index++)
                  _IngredientRow(
                    key: ValueKey(_ingredients[index]),
                    store: widget.store,
                    draft: _ingredients[index],
                    onRemove: () => _removeIngredient(index),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    super.key,
    required this.store,
    required this.draft,
    required this.onRemove,
  });

  final AppStore store;
  final _IngredientDraft draft;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: ProductAutocompleteField(
              store: store,
              controller: draft.nameController,
              onSelected: (product) => draft.unit = product.defaultUnit,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: draft.amountController,
              decoration: const InputDecoration(labelText: 'Quantité'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final text = value?.trim().replaceAll(',', '.') ?? '';
                if (text.isEmpty) return null;
                final amount = double.tryParse(text);
                return amount == null || amount <= 0 ? 'Nombre invalide' : null;
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<MeasurementUnit>(
              initialValue: draft.unit,
              decoration: const InputDecoration(labelText: 'Unité'),
              items: [
                for (final unit in MeasurementUnit.values)
                  DropdownMenuItem(value: unit, child: Text(unit.symbol)),
              ],
              onChanged: (unit) => draft.unit = unit ?? MeasurementUnit.piece,
            ),
          ),
          IconButton(
            tooltip: 'Retirer',
            onPressed: onRemove,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ],
      ),
    );
  }
}

class _IngredientDraft {
  _IngredientDraft({
    String name = '',
    String amount = '',
    this.unit = MeasurementUnit.piece,
  }) : nameController = TextEditingController(text: name),
       amountController = TextEditingController(text: amount);

  factory _IngredientDraft.fromIngredient(
    RecipeIngredient ingredient,
    String productName,
  ) {
    return _IngredientDraft(
      name: productName,
      amount: ingredient.quantity?.amount.toString() ?? '',
      unit: ingredient.quantity?.unit ?? MeasurementUnit.piece,
    );
  }

  final TextEditingController nameController;
  final TextEditingController amountController;
  MeasurementUnit unit;

  void dispose() {
    nameController.dispose();
    amountController.dispose();
  }
}
