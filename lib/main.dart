import 'package:flutter/material.dart';

import 'data/app_store.dart';
import 'data/product_seed_loader.dart';
import 'features/planning/week_screen.dart';
import 'features/products/product_screen.dart';
import 'features/recipes/recipe_screen.dart';
import 'features/shopping/shopping_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  store.importProducts(await const ProductSeedLoader().load());
  runApp(RapiComiApp(store: store));
}

class RapiComiApp extends StatefulWidget {
  const RapiComiApp({super.key, this.store});

  final AppStore? store;

  @override
  State<RapiComiApp> createState() => _RapiComiAppState();
}

class _RapiComiAppState extends State<RapiComiApp> {
  late final AppStore _store = widget.store ?? AppStore();

  @override
  void dispose() {
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rapi Comi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: AppShell(store: _store),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});

  final AppStore store;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _destinations = [
    _Destination('Semaine', Icons.calendar_view_week_outlined),
    _Destination('Recettes', Icons.menu_book_outlined),
    _Destination('Produits', Icons.inventory_2_outlined),
    _Destination('Courses', Icons.shopping_cart_outlined),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final destination = _destinations[_selectedIndex];

    return Scaffold(
      appBar: AppBar(title: Text(destination.label)),
      body: switch (_selectedIndex) {
        0 => WeekScreen(store: widget.store),
        1 => RecipeScreen(store: widget.store),
        2 => ProductScreen(store: widget.store),
        _ => ShoppingScreen(store: widget.store),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          for (final item in _destinations)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon);

  final String label;
  final IconData icon;
}
