import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../screens/product_details_screen.dart';
import '../utils/catalog_utils.dart';
import '../data/products_api_client.dart';
import '../data/products_data.dart';
import '../data/products_repository.dart';
import '../models/product.dart';
import '../widgets/product_tile.dart';

class HomeScreen extends StatefulWidget {
  final ProductsRepository? repository;

  const HomeScreen({super.key, this.repository});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? selectedCategory;
  String searchQuery = '';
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
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        selectedColor: const Color(0xFF5B5FEF),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? const Color(0xFF5B5FEF) : const Color(0xFFE5E7EB),
        ),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF52525B),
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
          final catalog = snapshot.data ?? const <Product>[];
          var visibles = selectedCategory == null
              ? catalog
              : byCategory(catalog, selectedCategory!);
          if (searchQuery.isNotEmpty) {
            visibles = visibles
                .where(
                  (product) => product.title.toLowerCase().contains(
                    searchQuery.toLowerCase(),
                  ),
                )
                .toList();
          }

          return CustomScrollView(
            slivers: [
              _buildHeader(catalog),
              if (_usesDemoCatalog)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFF9A6700),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Catalogue de démonstration. Configurez PRODUCTS_API_URL pour charger les produits Google Sheets.',
                            style: TextStyle(
                              color: Color(0xFF7A5300),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const SliverFillRemaining(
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
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bienvenue chez',
                          style: TextStyle(
                            color: Color(0xFF71717A),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'MiniShop',
                          style: TextStyle(
                            color: Color(0xFF18181B),
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE7E7EE)),
                    ),
                    child: IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'La fonctionnalité panier n’est pas encore disponible.',
                            ),
                          ),
                        );
                      },
                      tooltip: 'Panier',
                      icon: const Icon(Icons.shopping_bag_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                onChanged: (value) => setState(() => searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Rechercher un produit',
                  hintStyle: const TextStyle(color: Color(0xFFA1A1AA)),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF71717A),
                  ),
                  suffixIcon: searchQuery.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => setState(() => searchQuery = ''),
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              if (catalog.isNotEmpty) ...[
                const SizedBox(height: 18),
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
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: const Color(0xFFA1A1AA)),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF52525B),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF71717A)),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
