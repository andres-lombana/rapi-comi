import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../domain/domain.dart';

class ProductAutocompleteField extends StatefulWidget {
  const ProductAutocompleteField({
    super.key,
    required this.store,
    required this.controller,
    this.label = 'Produit',
    this.autofocus = false,
    this.onSelected,
  });

  final AppStore store;
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final ValueChanged<Product>? onSelected;

  @override
  State<ProductAutocompleteField> createState() =>
      _ProductAutocompleteFieldState();
}

class _ProductAutocompleteFieldState extends State<ProductAutocompleteField> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<Product>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      displayStringForOption: (product) => product.name,
      optionsBuilder: (value) => widget.store.searchProducts(value.text),
      onSelected: (product) {
        widget.controller.text = product.name;
        widget.onSelected?.call(product);
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          autofocus: widget.autofocus,
          decoration: InputDecoration(labelText: widget.label),
          onFieldSubmitted: (_) => onSubmitted(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260, maxWidth: 360),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (_, index) {
                  final product = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    title: Text(product.name),
                    subtitle: product.aliases.isEmpty
                        ? null
                        : Text(product.aliases.join(', '), maxLines: 1),
                    onTap: () => onSelected(product),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
