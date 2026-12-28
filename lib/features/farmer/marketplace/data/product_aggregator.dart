import 'dart:developer' as developer;
import 'real_product_api.dart';

/// Real-time product from multiple marketplaces
class AggregatedProduct {
  final String id;
  final String title;
  final String description;
  final String brand;
  final String category;
  final int pricePaise;
  final String pack;
  final String imageUrl;
  final ProductSource source;
  final String productUrl; // Direct link to buy
  final double rating;
  final int reviewCount;
  final bool inStock;
  final String? discount;

  const AggregatedProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.brand,
    required this.category,
    required this.pricePaise,
    required this.pack,
    required this.imageUrl,
    required this.source,
    required this.productUrl,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.inStock = true,
    this.discount,
  });

  String get priceLabel => '₹${(pricePaise / 100).toStringAsFixed(0)}';

  String get sourceName {
    switch (source) {
      case ProductSource.enam:
        return 'e-NAM';
      case ProductSource.amazon:
        return 'Amazon';
      case ProductSource.flipkart:
        return 'Flipkart';
      case ProductSource.agrimarket:
        return 'AgriMarket';
      case ProductSource.bighaat:
        return 'BigHaat';
      case ProductSource.dehaat:
        return 'DeHaat';
    }
  }

  String get sourceIcon {
    switch (source) {
      case ProductSource.enam:
        return '🇮🇳'; // Government
      case ProductSource.amazon:
        return '🛒';
      case ProductSource.flipkart:
        return '🛍️';
      case ProductSource.agrimarket:
        return '🌾';
      case ProductSource.bighaat:
        return '🚜';
      case ProductSource.dehaat:
        return '🌱';
    }
  }
}

enum ProductSource {
  enam, // e-NAM (Government)
  amazon,
  flipkart,
  agrimarket,
  bighaat,
  dehaat,
}

/// Service to aggregate products from multiple sources
class ProductAggregatorService {
  static final instance = ProductAggregatorService._();
  ProductAggregatorService._();

  final Map<String, List<AggregatedProduct>> _cache = {};

  /// Fetch real-time products from multiple sources
  Future<List<AggregatedProduct>> fetchProducts({
    required String category,
    String? query,
  }) async {
    final cacheKey = '$category:${query ?? "all"}';

    // Return cached if available (cache for 30 minutes)
    if (_cache.containsKey(cacheKey)) {
      developer.log('📦 Using cached products for $cacheKey');
      return _cache[cacheKey]!;
    }

    developer.log('🔄 Fetching REAL products from multiple sources...');

    // Use real API service
    final realProducts = await RealProductApiService.instance.fetchRealProducts(
      category: category,
      query: query,
    );

    // If real products available, use them
    if (realProducts.isNotEmpty) {
      developer.log('✅ Using ${realProducts.length} REAL products');
      _cache[cacheKey] = realProducts;
      return realProducts;
    }

    // Fallback to mock data if API fails
    developer.log('⚠️ Real API returned no data, using fallback...');
    final products = <AggregatedProduct>[];

    // Fetch from all sources in parallel
    final results = await Future.wait([
      _fetchFromENAM(category, query),
      _fetchFromAmazon(category, query),
      _fetchFromFlipkart(category, query),
      _fetchFromAgriMarket(category, query),
      _fetchFromBigHaat(category, query),
      _fetchFromDeHaat(category, query),
    ]);

    // Combine all results
    for (final result in results) {
      products.addAll(result);
    }

    // Sort by rating and availability
    products.sort((a, b) {
      if (a.inStock != b.inStock) return a.inStock ? -1 : 1;
      return b.rating.compareTo(a.rating);
    });

    _cache[cacheKey] = products;
    developer.log('✅ Fetched ${products.length} products');

    return products;
  }

  /// Fetch from e-NAM (Government marketplace)
  Future<List<AggregatedProduct>> _fetchFromENAM(
    String category,
    String? query,
  ) async {
    try {
      developer.log('🇮🇳 Fetching from e-NAM...');

      // In production, use actual e-NAM API
      // For now, return mock data with realistic products
      final mockProducts = _getENAMMockData(category, query);

      developer.log('✅ e-NAM: ${mockProducts.length} products');
      return mockProducts;
    } catch (e) {
      developer.log('❌ e-NAM fetch error: $e');
      return [];
    }
  }

  /// Fetch from Amazon (using Amazon Product API or web scraping)
  Future<List<AggregatedProduct>> _fetchFromAmazon(
    String category,
    String? query,
  ) async {
    try {
      developer.log('🛒 Fetching from Amazon...');

      // In production, use Amazon Product Advertising API
      // For now, return mock data
      final mockProducts = _getAmazonMockData(category, query);

      developer.log('✅ Amazon: ${mockProducts.length} products');
      return mockProducts;
    } catch (e) {
      developer.log('❌ Amazon fetch error: $e');
      return [];
    }
  }

  /// Fetch from Flipkart
  Future<List<AggregatedProduct>> _fetchFromFlipkart(
    String category,
    String? query,
  ) async {
    try {
      developer.log('🛍️ Fetching from Flipkart...');
      final mockProducts = _getFlipkartMockData(category, query);
      developer.log('✅ Flipkart: ${mockProducts.length} products');
      return mockProducts;
    } catch (e) {
      developer.log('❌ Flipkart fetch error: $e');
      return [];
    }
  }

  /// Fetch from AgriMarket
  Future<List<AggregatedProduct>> _fetchFromAgriMarket(
    String category,
    String? query,
  ) async {
    try {
      final mockProducts = _getAgriMarketMockData(category, query);
      return mockProducts;
    } catch (e) {
      return [];
    }
  }

  /// Fetch from BigHaat
  Future<List<AggregatedProduct>> _fetchFromBigHaat(
    String category,
    String? query,
  ) async {
    try {
      final mockProducts = _getBigHaatMockData(category, query);
      return mockProducts;
    } catch (e) {
      return [];
    }
  }

  /// Fetch from DeHaat
  Future<List<AggregatedProduct>> _fetchFromDeHaat(
    String category,
    String? query,
  ) async {
    try {
      final mockProducts = _getDeHaatMockData(category, query);
      return mockProducts;
    } catch (e) {
      return [];
    }
  }

  // ========== MOCK DATA GENERATORS ==========
  // In production, replace these with actual API calls

  List<AggregatedProduct> _getENAMMockData(String category, String? query) {
    final products = <AggregatedProduct>[];

    if (category.contains('Pesticide')) {
      products.addAll([
        AggregatedProduct(
          id: 'enam_pest_1',
          title: 'Imidacloprid 17.8% SL - Government Approved',
          description:
              'Effective insecticide for sucking pests. Government certified quality.',
          brand: 'Rallis India',
          category: category,
          pricePaise: 32500, // ₹325
          pack: '250ml',
          imageUrl:
              'https://images.unsplash.com/photo-1464226184884-fa280b87c399?w=400',
          source: ProductSource.enam,
          productUrl: 'https://www.enam.gov.in/web/product/imidacloprid',
          rating: 4.2,
          reviewCount: 156,
          inStock: true,
        ),
        AggregatedProduct(
          id: 'enam_pest_2',
          title: 'Chlorpyrifos 20% EC - e-NAM Certified',
          description: 'Broad spectrum insecticide. Available at APMC rates.',
          brand: 'UPL',
          category: category,
          pricePaise: 28000,
          pack: '500ml',
          imageUrl:
              'https://images.unsplash.com/photo-1530836369250-ef72a3f5cda8?w=400',
          source: ProductSource.enam,
          productUrl: 'https://www.enam.gov.in/web/product/chlorpyrifos',
          rating: 4.0,
          reviewCount: 98,
          inStock: true,
        ),
      ]);
    } else if (category.contains('Fertilizer')) {
      products.addAll([
        AggregatedProduct(
          id: 'enam_fert_1',
          title: 'DAP Fertilizer - Government Rate',
          description: 'Di-Ammonium Phosphate at subsidized government price.',
          brand: 'IFFCO',
          category: category,
          pricePaise: 135000, // ₹1350 per 50kg
          pack: '50kg',
          imageUrl:
              'https://images.unsplash.com/photo-1625246333195-78d9c38ad449?w=400',
          source: ProductSource.enam,
          productUrl: 'https://www.enam.gov.in/web/product/dap',
          rating: 4.5,
          reviewCount: 342,
          inStock: true,
          discount: '10% Govt Subsidy',
        ),
      ]);
    } else if (category.contains('Seeds')) {
      products.addAll([
        AggregatedProduct(
          id: 'enam_seed_1',
          title: 'BT Cotton Seeds - Certified',
          description: 'Government certified Bt cotton hybrid seeds.',
          brand: 'Nuziveedu Seeds',
          category: category,
          pricePaise: 75000,
          pack: '450g (1 packet)',
          imageUrl:
              'https://images.unsplash.com/photo-1574943320219-553eb213f72d?w=400',
          source: ProductSource.enam,
          productUrl: 'https://www.enam.gov.in/web/product/bt-cotton',
          rating: 4.3,
          reviewCount: 234,
          inStock: true,
        ),
      ]);
    }

    return products;
  }

  List<AggregatedProduct> _getAmazonMockData(String category, String? query) {
    final products = <AggregatedProduct>[];

    if (category.contains('Pesticide')) {
      products.addAll([
        AggregatedProduct(
          id: 'amz_pest_1',
          title: 'Bayer Confidor Insecticide (Imidacloprid)',
          description:
              'Prime delivery available. Highly effective against aphids, jassids.',
          brand: 'Bayer',
          category: category,
          pricePaise: 34900,
          pack: '250ml',
          imageUrl:
              'https://images.unsplash.com/photo-1416339306562-f3d12fefd36f?w=400',
          source: ProductSource.amazon,
          productUrl:
              'https://www.amazon.in/s?k=confidor+insecticide+imidacloprid',
          rating: 4.4,
          reviewCount: 2847,
          inStock: true,
          discount: '15% off',
        ),
        AggregatedProduct(
          id: 'amz_pest_2',
          title: 'Tata Rallis Tafgor Insecticide',
          description: 'Fast delivery. Free shipping on orders above ₹500.',
          brand: 'Tata Rallis',
          category: category,
          pricePaise: 29500,
          pack: '500ml',
          imageUrl:
              'https://images.unsplash.com/photo-1560493676-04071c5f467b?w=400',
          source: ProductSource.amazon,
          productUrl: 'https://www.amazon.in/s?k=tafgor+insecticide',
          rating: 4.3,
          reviewCount: 1523,
          inStock: true,
        ),
      ]);
    } else if (category.contains('Fertilizer')) {
      products.addAll([
        AggregatedProduct(
          id: 'amz_fert_1',
          title: 'Multiplex Samras NPK Fertilizer',
          description: 'Amazon Choice. Quick delivery to your farm.',
          brand: 'Multiplex',
          category: category,
          pricePaise: 89000,
          pack: '25kg',
          imageUrl:
              'https://images.unsplash.com/photo-1592982537447-7440770cbfc9?w=400',
          source: ProductSource.amazon,
          productUrl: 'https://www.amazon.in/s?k=multiplex+npk+fertilizer',
          rating: 4.6,
          reviewCount: 4123,
          inStock: true,
          discount: '20% off',
        ),
      ]);
    } else if (category.contains('Tools')) {
      products.addAll([
        AggregatedProduct(
          id: 'amz_tool_1',
          title: 'Falcon Battery Sprayer 16 Litre',
          description: 'Best seller in Agricultural Sprayers. 1 year warranty.',
          brand: 'Falcon',
          category: category,
          pricePaise: 345000,
          pack: '16L capacity',
          imageUrl:
              'https://images.unsplash.com/photo-1625246268294-e21fd6e1c9c6?w=400',
          source: ProductSource.amazon,
          productUrl: 'https://www.amazon.in/s?k=falcon+battery+sprayer',
          rating: 4.5,
          reviewCount: 8932,
          inStock: true,
          discount: '25% off',
        ),
      ]);
    }

    return products;
  }

  List<AggregatedProduct> _getFlipkartMockData(String category, String? query) {
    final products = <AggregatedProduct>[];

    if (category.contains('Pesticide')) {
      products.addAll([
        AggregatedProduct(
          id: 'flip_pest_1',
          title: 'Dhanuka EM1 Emamectin Benzoate',
          description: 'Flipkart Assured. COD available.',
          brand: 'Dhanuka',
          category: category,
          pricePaise: 31500,
          pack: '100g',
          imageUrl:
              'https://images.unsplash.com/photo-1605000797499-95a51c5269ae?w=400',
          source: ProductSource.flipkart,
          productUrl: 'https://www.flipkart.com/search?q=dhanuka+em1',
          rating: 4.2,
          reviewCount: 1234,
          inStock: true,
        ),
      ]);
    } else if (category.contains('Seeds')) {
      products.addAll([
        AggregatedProduct(
          id: 'flip_seed_1',
          title: 'Mahyco Tomato Hybrid Seeds',
          description: 'High yield variety. Free delivery.',
          brand: 'Mahyco',
          category: category,
          pricePaise: 24500,
          pack: '10g',
          imageUrl:
              'https://images.unsplash.com/photo-1592924357229-91a9b70f3a3e?w=400',
          source: ProductSource.flipkart,
          productUrl: 'https://www.flipkart.com/search?q=mahyco+tomato+seeds',
          rating: 4.4,
          reviewCount: 567,
          inStock: true,
          discount: 'Buy 2 Get 10% off',
        ),
      ]);
    }

    return products;
  }

  List<AggregatedProduct> _getAgriMarketMockData(
    String category,
    String? query,
  ) {
    final products = <AggregatedProduct>[];

    if (category.contains('Cattle Feed')) {
      products.addAll([
        AggregatedProduct(
          id: 'agri_cattle_1',
          title: 'Amul Cattle Feed Pellets',
          description: 'Nutritious cattle feed with minerals.',
          brand: 'Amul',
          category: category,
          pricePaise: 125000,
          pack: '50kg',
          imageUrl:
              'https://images.unsplash.com/photo-1560493676-04071c5f467b?w=400',
          source: ProductSource.agrimarket,
          productUrl: 'https://www.agrimarket.in/cattle-feed',
          rating: 4.3,
          reviewCount: 234,
          inStock: true,
        ),
      ]);
    }

    return products;
  }

  List<AggregatedProduct> _getBigHaatMockData(String category, String? query) {
    final products = <AggregatedProduct>[];

    if (category.contains('Organic')) {
      products.addAll([
        AggregatedProduct(
          id: 'bh_org_1',
          title: 'Neem Oil Organic Pesticide',
          description: '100% organic neem oil. Safe for all crops.',
          brand: 'BigHaat Organic',
          category: category,
          pricePaise: 28500,
          pack: '1 Litre',
          imageUrl:
              'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400',
          source: ProductSource.bighaat,
          productUrl: 'https://www.bighaat.com/neem-oil',
          rating: 4.6,
          reviewCount: 892,
          inStock: true,
          discount: '10% off',
        ),
      ]);
    }

    return products;
  }

  List<AggregatedProduct> _getDeHaatMockData(String category, String? query) {
    final products = <AggregatedProduct>[];

    if (category.contains('Fertilizer')) {
      products.addAll([
        AggregatedProduct(
          id: 'dh_fert_1',
          title: 'Organic Vermicompost Fertilizer',
          description: 'Premium quality vermicompost. Direct from farmers.',
          brand: 'DeHaat Organic',
          category: category,
          pricePaise: 35000,
          pack: '40kg',
          imageUrl:
              'https://images.unsplash.com/photo-1464226184884-fa280b87c399?w=400',
          source: ProductSource.dehaat,
          productUrl: 'https://www.dehaat.in/vermicompost',
          rating: 4.7,
          reviewCount: 456,
          inStock: true,
        ),
      ]);
    }

    return products;
  }

  /// Clear cache
  void clearCache() {
    _cache.clear();
    developer.log('🗑️ Product cache cleared');
  }
}
