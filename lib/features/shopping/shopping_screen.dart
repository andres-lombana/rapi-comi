import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../domain/domain.dart';
import '../products/product_autocomplete.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  @override
  void initState() {
    super.initState();
    widget.store.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _addManualItem() async {
    final controller = TextEditingController();
    var categoryId = 'other';
    final item = await showDialog<(String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ajouter aux courses'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProductAutocompleteField(
                store: widget.store,
                controller: controller,
                autofocus: true,
                onSelected: (product) =>
                    setDialogState(() => categoryId = product.categoryId),
              ),
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: [
                  for (final category in shoppingCategories)
                    DropdownMenuItem(
                      value: category.$1,
                      child: Text(category.$2),
                    ),
                ],
                onChanged: (value) =>
                    setDialogState(() => categoryId = value ?? 'other'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (controller.text.trim(), categoryId)),
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (item != null && item.$1.isNotEmpty) {
      widget.store.addManualItem(item.$1, categoryId: item.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final requirements = const ShoppingListBuilder().build(
      plannedMeals: widget.store.plannedMeals,
      recipes: widget.store.recipeMap,
      products: widget.store.productMap,
      manualItems: widget.store.manualItems,
    );
    final manualProductIds = widget.store.manualItems
        .map((item) => item.productId)
        .toSet();

    return Scaffold(
      body: requirements.isEmpty
          ? const Center(child: Text('La liste de courses est vide.'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 80),
              itemCount: requirements.length,
              itemBuilder: (_, index) {
                final requirement = requirements[index];
                final showCategory =
                    index == 0 ||
                    requirements[index - 1].product.categoryId !=
                        requirement.product.categoryId;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showCategory)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          categoryName(requirement.product.categoryId),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    CheckboxListTile(
                      value: widget.store.isProductChecked(
                        requirement.product.id,
                      ),
                      onChanged: (checked) => widget.store.setProductChecked(
                        requirement.product.id,
                        checked ?? false,
                      ),
                      title: Text(requirement.product.name),
                      subtitle: Text(formatRequirement(requirement)),
                      secondary:
                          manualProductIds.contains(requirement.product.id)
                          ? IconButton(
                              tooltip: 'Retirer des courses',
                              onPressed: () => widget.store.removeManualItem(
                                requirement.product.id,
                              ),
                              icon: const Icon(Icons.delete_outline),
                            )
                          : null,
                    ),
                  ],
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Ajouter un produit',
        onPressed: _addManualItem,
        icon: const Icon(Icons.add),
        label: const Text('Produit'),
      ),
    );
  }
}

String formatRequirement(ShoppingRequirement requirement) {
  final quantity = requirement.quantity;
  if (quantity == null) return 'Quantité à préciser';

  var amount = quantity.amount;
  var symbol = quantity.unit.symbol;
  if (quantity.unit == MeasurementUnit.gram && amount >= 1000) {
    amount /= 1000;
    symbol = MeasurementUnit.kilogram.symbol;
  } else if (quantity.unit == MeasurementUnit.milliliter && amount >= 1000) {
    amount /= 1000;
    symbol = MeasurementUnit.liter.symbol;
  }
  final number = amount == amount.roundToDouble()
      ? amount.toInt().toString()
      : amount.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  final suffix = requirement.quantityIncomplete ? ' + quantité à préciser' : '';
  return '$number $symbol$suffix';
}

String categoryName(String id) => switch (id) {
  'food' => 'Alimentation',
  'vegetables' => 'Fruits et légumes',
  'meat' => 'Viandes',
  'groceries' => 'Épicerie',
  'cleaning' => 'Entretien',
  'hygiene' => 'Hygiène',
  _ => 'Autres',
};

const shoppingCategories = <(String, String)>[
  ('other', 'Autres'),
  ('cleaning', 'Entretien'),
  ('hygiene', 'Hygiène'),
  ('groceries', 'Épicerie'),
  ('food', 'Alimentation'),
];
