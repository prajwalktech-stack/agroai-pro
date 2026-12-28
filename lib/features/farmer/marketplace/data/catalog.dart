import 'dart:collection';

enum Sort { popularity, priceLowToHigh, priceHighToLow }

class Product {
  final String id;
  final String title;
  final String brand;
  final int pricePaise; // store in paise to avoid floating precision
  final String pack; // e.g., "250 ml"
  final String category; // e.g., 'Pesticides'
  final String? imageAsset; // optional local asset
  final int popularity; // arbitrary likes/score for sorting

  const Product({
    required this.id,
    required this.title,
    required this.brand,
    required this.pricePaise,
    required this.pack,
    required this.category,
    this.imageAsset,
    this.popularity = 0,
  });

  String get priceLabel {
    final rupees = pricePaise / 100.0;
    // Simple INR formatting without intl for brevity; actual UI uses display only
    return '₹${rupees.toStringAsFixed(0)}';
  }
}

class CatalogService {
  CatalogService._();
  static final CatalogService instance = CatalogService._();

  // A tiny in-memory catalog to start with; can be replaced by API later
  static final List<Product> _all = [
    Product(
      id: 'p1',
      title: 'ACROBAT',
      brand: 'BASF',
      pricePaise: 399000, // ₹3,990
      pack: '1 kilogram',
      category: 'Pesticides',
      popularity: 90,
    ),
    Product(
      id: 'p2',
      title: 'AEROWON',
      brand: 'GAPL',
      pricePaise: 9000, // ₹90
      pack: '100 gram',
      category: 'Pesticides',
      popularity: 60,
    ),
    Product(
      id: 'p3',
      title: 'Confidor',
      brand: 'Bayer',
      pricePaise: 45000, // ₹450
      pack: '100 ml',
      category: 'Pesticides',
      popularity: 100,
    ),
    Product(
      id: 'p4',
      title: 'Amistar',
      brand: 'Syngenta',
      pricePaise: 128000, // ₹1,280
      pack: '250 ml',
      category: 'Pesticides',
      popularity: 75,
    ),
    Product(
      id: 'f1',
      title: 'Urea',
      brand: 'IFFCO',
      pricePaise: 26600, // ₹266
      pack: '45 kg bag',
      category: 'Fertilizers',
      popularity: 95,
    ),
    Product(
      id: 's1',
      title: 'Hybrid Tomato Seeds',
      brand: 'Syngenta',
      pricePaise: 75000, // ₹750
      pack: '10 gram',
      category: 'Seeds',
      popularity: 65,
    ),
    Product(
      id: 'op1',
      title: 'Neem Oil',
      brand: 'Organic Farms',
      pricePaise: 29900,
      pack: '500 ml',
      category: 'Organic Crop Protection',
      popularity: 70,
    ),
    Product(
      id: 'on1',
      title: 'Vermicompost',
      brand: 'Green Earth',
      pricePaise: 49900,
      pack: '5 kg',
      category: 'Organic Crop Nutrition',
      popularity: 55,
    ),
    // Cattle Feed
    Product(
      id: 'cf1',
      title: 'Clean Jer',
      brand: 'GAPL',
      pricePaise: 19000,
      pack: '500 millilitre',
      category: 'Cattle Feed',
      popularity: 80,
    ),
    Product(
      id: 'cf2',
      title: 'Clean Jer',
      brand: 'GAPL',
      pricePaise: 25000,
      pack: '1 kilogram',
      category: 'Cattle Feed',
      popularity: 85,
    ),
    // Tools and Machinery
    Product(
      id: 'tm1',
      title: 'SPARTAN MANUAL SEEDER 12T',
      brand: 'GAPL',
      pricePaise: 709900,
      pack: '1 unit',
      category: 'Tools and Machinery',
      popularity: 50,
    ),
    Product(
      id: 'tm2',
      title: 'SPRAY MACHINE DS EAZY',
      brand: 'NEPTUNE',
      pricePaise: 756000,
      pack: '2 unit',
      category: 'Tools and Machinery',
      popularity: 65,
    ),
  ];

  UnmodifiableListView<Product> byCategory(String category) =>
      UnmodifiableListView(_all.where((p) => p.category == category));

  List<Product> byCategorySorted(
    String category, {
    Sort sort = Sort.popularity,
    int? minPaise,
    int? maxPaise,
    String? query,
  }) {
    Iterable<Product> it = _all.where((p) => p.category == category);
    if (query != null && query.trim().isNotEmpty) {
      final q = query.toLowerCase();
      it = it.where(
        (p) =>
            p.title.toLowerCase().contains(q) ||
            p.brand.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q),
      );
    }
    if (minPaise != null) it = it.where((p) => p.pricePaise >= minPaise);
    if (maxPaise != null) it = it.where((p) => p.pricePaise <= maxPaise);
    final list = it.toList();
    switch (sort) {
      case Sort.priceLowToHigh:
        list.sort((a, b) => a.pricePaise.compareTo(b.pricePaise));
        break;
      case Sort.priceHighToLow:
        list.sort((a, b) => b.pricePaise.compareTo(a.pricePaise));
        break;
      case Sort.popularity:
        list.sort((a, b) => b.popularity.compareTo(a.popularity));
        break;
    }
    return list;
  }

  List<String> get categories => _all.map((e) => e.category).toSet().toList();

  Product? getById(String id) => _all.firstWhere(
    (e) => e.id == id,
    orElse: () => const Product(
      id: 'na',
      title: 'Unknown',
      brand: 'Unknown',
      pricePaise: 0,
      pack: '',
      category: 'Unknown',
    ),
  );
}
