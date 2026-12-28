/// Product recommendation model for agricultural products
class ProductRecommendation {
  final String id;
  final String name;
  final String description;
  final String
  category; // 'fertilizer', 'pesticide', 'fungicide', 'organic', 'tool'
  final double price;
  final String currency; // 'INR', 'USD'
  final String? imageUrl;
  final List<PurchaseLink> purchaseLinks;
  final double rating; // 0-5
  final int reviewCount;
  final String? brand;
  final String? dosage; // e.g., "500ml per 10L water"
  final List<String> benefits;
  final bool isOrganic;
  final bool isPrescriptionRequired;

  const ProductRecommendation({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    this.currency = 'INR',
    this.imageUrl,
    required this.purchaseLinks,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.brand,
    this.dosage,
    this.benefits = const [],
    this.isOrganic = false,
    this.isPrescriptionRequired = false,
  });

  String get formattedPrice {
    if (currency == 'INR') {
      return '₹${price.toStringAsFixed(0)}';
    }
    return '\$$price';
  }
}

/// Purchase link model
class PurchaseLink {
  final String
  platform; // 'amazon', 'flipkart', 'bigbasket', 'agricultural_store', 'google'
  final String url;
  final String displayName;
  final String? logoAsset; // Optional logo asset path

  const PurchaseLink({
    required this.platform,
    required this.url,
    required this.displayName,
    this.logoAsset,
  });

  static PurchaseLink amazon(String productId) => PurchaseLink(
    platform: 'amazon',
    url: 'https://www.amazon.in/dp/$productId',
    displayName: 'Amazon',
    logoAsset: 'assets/logos/amazon.png',
  );

  static PurchaseLink flipkart(String productId) => PurchaseLink(
    platform: 'flipkart',
    url: 'https://www.flipkart.com/product/p/$productId',
    displayName: 'Flipkart',
    logoAsset: 'assets/logos/flipkart.png',
  );

  static PurchaseLink bigbasket(String query) => PurchaseLink(
    platform: 'bigbasket',
    url: 'https://www.bigbasket.com/ps/?q=${Uri.encodeComponent(query)}',
    displayName: 'BigBasket',
    logoAsset: 'assets/logos/bigbasket.png',
  );

  static PurchaseLink google(String query) => PurchaseLink(
    platform: 'google',
    url: 'https://www.google.com/search?q=${Uri.encodeComponent(query)}',
    displayName: 'Google Search',
  );

  static PurchaseLink agrostar(String query) => PurchaseLink(
    platform: 'agrostar',
    url: 'https://www.agrostar.in/search?q=${Uri.encodeComponent(query)}',
    displayName: 'AgroStar',
  );

  static PurchaseLink amazonAgri(String productId) => PurchaseLink(
    platform: 'amazon',
    url: 'https://www.amazon.in/s?k=${Uri.encodeComponent(productId)}',
    displayName: 'Amazon Agri',
  );
}

/// Health status for plants
enum PlantHealthStatus { healthy, diseased, uncertain }

/// Plant care recommendation model (for healthy plants)
class PlantCareRecommendation {
  final String title;
  final String description;
  final String icon; // emoji or icon name
  final List<String> tips;
  final List<ProductRecommendation> recommendedProducts;

  const PlantCareRecommendation({
    required this.title,
    required this.description,
    required this.icon,
    required this.tips,
    this.recommendedProducts = const [],
  });
}
