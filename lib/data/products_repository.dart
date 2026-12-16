import '../models/product.dart';
import 'products_api_client.dart';

abstract class ProductsRepository {
  Future<List<Product>> fetchProducts();
}

class ApiProductsRepository implements ProductsRepository {
  final ProductsApiClient apiClient;

  ApiProductsRepository({required this.apiClient});

  @override
  Future<List<Product>> fetchProducts() => apiClient.fetchProducts();
}

class StaticProductsRepository implements ProductsRepository {
  final List<Product> products;

  StaticProductsRepository({required this.products});

  @override
  Future<List<Product>> fetchProducts() async => products;
}
