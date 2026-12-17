import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../data/shopping_state.dart';
import '../screens/product_details_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/stock_chat_screen.dart';
import '../screens/order_status_screen.dart';
import '../utils/catalog_utils.dart';
import '../data/products_api_client.dart';
import '../data/products_data.dart';
import '../data/products_repository.dart';
import '../models/product.dart';
import '../widgets/product_tile.dart';
import '../widgets/theme_mode_button.dart';

class HomeScreen extends StatefulWidget {
  final ProductsRepository? repository;

  const HomeScreen({super.key, this.repository});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ColorScheme get cs => Theme.of(context).colorScheme;
  String? selectedCategory;
  String searchQuery = '';
  String sortOrder = 'Recommande';
  bool inStockOnly = false;
  bool get _usesDemoCatalog =>
      widget.repository == null && !AppConfig.hasProductsApiUrl;
  late ProductsRepository _repository;
  late Future<List<Product>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ??
        (AppConfig.hasProductsApiUrl
            ? ApiProductsRepository(
                apiClient: ProductsApiClient(
                  endpoint: AppConfig.productsApiUrl.trim(),
                ),
              )
            : StaticProductsRepository(products: products));
    _loadProducts();
  }

  void _loadProducts() {
    setState(() {
      _productsFuture = _repository.fetchProducts();
    });
  }

  Widget _chip(String label, String? value) {
    final isSelected = selectedCategory == value;
    return Padding(
      padding: EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        selectedColor: cs.primary,
        backgroundColor: cs.surfaceContainer,
        side: BorderSide(color: isSelected ? cs.primary : cs.outlineVariant),
        labelStyle: TextStyle(
          color: isSelected ? cs.onPrimary : cs.onSurface,
          fontWeight: FontWeight.w700,
        ),
        onSelected: (_) => setState(() => selectedCategory = value),
      ),
    );
  }

  String _categoryLabel(String category) {
    const labels = {
      'smartphones': 'Téléphones',
      'laptops': 'Ordinateurs',
      'mobile-accessories': 'Accessoires',
      'furniture': 'Mobilier',
      'home-decoration': 'Décoration',
      'groceries': 'Épicerie',
    };
    return labels[category] ?? category;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Product>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          final catalog = snapshot.data ?? <Product>[];
          var visibles = selectedCategory == null
              ? catalog
              : byCategory(catalog, selectedCategory!);
          if (searchQuery.isNotEmpty) {
            visibles = visibles
                .where(
                  (product) =>
                      [
                        product.title,
                        product.description,
                        product.brand ?? '',
                        product.sku ?? '',
                      ].any(
                        (field) => field.toLowerCase().contains(
                          searchQuery.toLowerCase(),
                        ),
                      ),
                )
                .toList();
          }
          if (inStockOnly) {
            visibles = visibles.where((product) => product.inStock).toList();
          }
          visibles = List<Product>.of(visibles);
          switch (sortOrder) {
            case 'Prix croissant':
              visibles.sort((a, b) => a.price.compareTo(b.price));
              break;
            case 'Prix decroissant':
              visibles.sort((a, b) => b.price.compareTo(a.price));
              break;
            case 'Nom':
              visibles.sort(
                (a, b) =>
                    a.title.toLowerCase().compareTo(b.title.toLowerCase()),
              );
              break;
          }

          return CustomScrollView(
            slivers: [
              _buildHeader(catalog),
              if (_usesDemoCatalog)
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.fromLTRB(20, 4, 20, 12),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: cs.onPrimaryContainer,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Catalogue de démonstration. Configurez PRODUCTS_API_URL pour charger les produits Google Sheets.',
                            style: TextStyle(
                              color: cs.onPrimaryContainer,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (snapshot.connectionState == ConnectionState.waiting)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                _buildStateSliver(
                  icon: Icons.cloud_off_rounded,
                  title: 'Impossible de charger le catalogue',
                  message: snapshot.error.toString(),
                  actionLabel: 'Réessayer',
                  onAction: _loadProducts,
                )
              else if (catalog.isEmpty)
                _buildStateSliver(
                  icon: Icons.inventory_2_outlined,
                  title: 'Aucun produit disponible',
                  message: 'Le catalogue connecté ne contient actuellement aucun article.',
                  actionLabel: 'Actualiser',
                  onAction: _loadProducts,
                )
              else if (visibles.isEmpty)
                _buildStateSliver(
                  icon: Icons.search_off_rounded,
                  title: 'Aucun produit trouvé',
                  message: 'Essayez une autre recherche ou catégorie.',
                  actionLabel: null,
                  onAction: null,
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      final crossAxisCount = width >= 900
                          ? 4
                          : (width >= 600 ? 3 : 2);
                      return SliverGrid(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final product = visibles[index];
                          return ProductTitle(
                            product: product,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      ProductDetailScreen(product: product),
                                ),
                              );
                            },
                          );
                        }, childCount: visibles.length),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: width >= 600 ? 0.78 : 0.68,
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  SliverToBoxAdapter _buildHeader(List<Product> catalog) {
    return SliverToBoxAdapter(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFC2410C), Color(0xFF9A3412)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bienvenue chez',
                            style: TextStyle(
                              color: Color(0xFFFFEDD5),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'TeckNo',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const ThemeModeButton(),
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      tooltip: 'Favoris',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FavoritesScreen(products: catalog),
                        ),
                      ),
                      icon: const Icon(Icons.favorite_border),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Panier',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CartScreen(catalog: catalog),
                        ),
                      ),
                      icon: AnimatedBuilder(
                        animation: cartStore,
                        builder: (context, _) => Badge(
                          isLabelVisible: cartStore.itemCount > 0,
                          label: Text(cartStore.itemCount.toString()),
                          child: const Icon(Icons.shopping_bag_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              TextField(
                onChanged: (value) => setState(() => searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Rechercher un produit',
                  hintStyle: TextStyle(color: cs.onSurfaceVariant),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                  suffixIcon: searchQuery.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => setState(() => searchQuery = ''),
                          icon: Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OrderStatusScreen()),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.local_shipping_outlined, color: cs.onPrimaryContainer),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Suivre ma commande',
                            style: TextStyle(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 16, color: cs.onPrimaryContainer),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: cs.secondaryContainer,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const StockChatScreen()),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          child: const Icon(Icons.smart_toy_outlined),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Assistant stock',
                                style: TextStyle(
                                  color: cs.onSecondaryContainer,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Posez vos questions sur les produits et leur disponibilite.',
                                style: TextStyle(
                                  color: cs.onSecondaryContainer,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: cs.onSecondaryContainer,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (catalog.isNotEmpty) ...[
                SizedBox(height: 18),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _chip('Tout', null),
                      for (final cat in categories(catalog))
                        _chip(_categoryLabel(cat), cat),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    DropdownButton<String>(
                      value: sortOrder,
                      onChanged: (value) =>
                          setState(() => sortOrder = value ?? 'Recommande'),
                      items: const [
                        DropdownMenuItem(
                          value: 'Recommande',
                          child: Text('Recommande'),
                        ),
                        DropdownMenuItem(
                          value: 'Prix croissant',
                          child: Text('Prix croissant'),
                        ),
                        DropdownMenuItem(
                          value: 'Prix decroissant',
                          child: Text('Prix decroissant'),
                        ),
                        DropdownMenuItem(value: 'Nom', child: Text('Nom')),
                      ],
                    ),
                    FilterChip(
                      label: const Text('En stock'),
                      selected: inStockOnly,
                      onSelected: (value) =>
                          setState(() => inStockOnly = value),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  SliverFillRemaining _buildStateSliver({
    required IconData icon,
    required String title,
    required String message,
    required String? actionLabel,
    required VoidCallback? onAction,
  }) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: cs.onSurfaceVariant),
              SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
              if (actionLabel != null && onAction != null) ...[
                SizedBox(height: 16),
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
