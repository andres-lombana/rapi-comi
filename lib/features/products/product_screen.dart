import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../domain/domain.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_refresh);
    _searchController.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.store.removeListener(_refresh);
    _searchController.removeListener(_refresh);
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _openEditor([Product? product]) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ProductEditorDialog(store: widget.store, product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();
    final products = query.isEmpty
        ? widget.store.products
        : widget.store.searchProducts(query, limit: 100);
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Rechercher un produit ou un alias',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: products.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final product = products[index];
                return ListTile(
                  title: Text(product.name),
                  subtitle: Text(
                    [
                      productCategoryName(product.categoryId),
                      product.defaultUnit.symbol,
                      if (product.aliases.isNotEmpty)
                        product.aliases.join(', '),
                    ].join(' · '),
                    maxLines: 2,
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _openEditor(product),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter un produit au catalogue',
        onPressed: _openEditor,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ProductEditorDialog extends StatefulWidget {
  const _ProductEditorDialog({required this.store, this.product});

  final AppStore store;
  final Product? product;

  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _aliasesController;
  late String _categoryId;
  late MeasurementUnit _defaultUnit;
  late bool _keptInStock;
  String? _error;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name);
    _aliasesController = TextEditingController(
      text: product?.aliases.join(', '),
    );
    _categoryId = product?.categoryId ?? 'food';
    _defaultUnit = product?.defaultUnit ?? MeasurementUnit.piece;
    _keptInStock = product?.keptInStock ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aliasesController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Le nom est obligatoire.');
      return;
    }
    final product = Product(
      id: widget.product?.id ?? widget.store.newProductId(),
      name: name,
      categoryId: _categoryId,
      aliases: _aliasesController.text
          .split(',')
          .map((alias) => alias.trim())
          .where((alias) => alias.isNotEmpty)
          .toSet()
          .toList(),
      defaultUnit: _defaultUnit,
      keptInStock: _keptInStock,
    );
    widget.store.saveProduct(product);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.product == null ? 'Nouveau produit' : 'Modifier le produit',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nom canonique'),
              ),
              TextField(
                controller: _aliasesController,
                decoration: const InputDecoration(
                  labelText: 'Alias séparés par des virgules',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: [
                  for (final category in productCategories)
                    DropdownMenuItem(
                      value: category.$1,
                      child: Text(category.$2),
                    ),
                ],
                onChanged: (value) => _categoryId = value ?? 'other',
              ),
              DropdownButtonFormField<MeasurementUnit>(
                initialValue: _defaultUnit,
                decoration: const InputDecoration(
                  labelText: 'Unité par défaut',
                ),
                items: [
                  for (final unit in MeasurementUnit.values)
                    DropdownMenuItem(value: unit, child: Text(unit.symbol)),
                ],
                onChanged: (value) =>
                    _defaultUnit = value ?? MeasurementUnit.piece,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Habituellement en stock'),
                value: _keptInStock,
                onChanged: (value) => setState(() => _keptInStock = value),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}

const productCategories = <(String, String)>[
  ('vegetables', 'Fruits et légumes'),
  ('meat', 'Viandes'),
  ('fish', 'Poissons'),
  ('dairy', 'Produits laitiers'),
  ('groceries', 'Épicerie'),
  ('bakery', 'Boulangerie'),
  ('frozen', 'Surgelés'),
  ('food', 'Alimentation'),
  ('cleaning', 'Entretien'),
  ('hygiene', 'Hygiène'),
  ('other', 'Autres'),
];

String productCategoryName(String id) =>
    productCategories
        .where((category) => category.$1 == id)
        .map((category) => category.$2)
        .firstOrNull ??
    'Autres';
