import 'package:cloud_firestore/cloud_firestore.dart';

enum StockStatus { inStock, low, unavailable }

extension StockStatusExt on StockStatus {
  String get label {
    switch (this) {
      case StockStatus.inStock:
        return 'In Stock';
      case StockStatus.low:
        return 'Low Stock';
      case StockStatus.unavailable:
        return 'Out of Stock';
    }
  }

  String toFirestore() => name;

  static StockStatus fromFirestore(String value) {
    return StockStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => StockStatus.unavailable,
    );
  }
}

class ProductInventory {
  final String productId;
  final String productName;
  final String category;
  final StockStatus status;
  final double? price;
  final String? unit;
  final DateTime lastUpdated;

  const ProductInventory({
    required this.productId,
    required this.productName,
    required this.category,
    required this.status,
    this.price,
    this.unit,
    required this.lastUpdated,
  });

  factory ProductInventory.fromFirestore(Map<String, dynamic> data) {
    return ProductInventory(
      productId: data['productId'] as String? ?? '',
      productName: data['productName'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      status: StockStatusExt.fromFirestore(
        data['status'] as String? ?? 'unavailable',
      ),
      price: (data['price'] as num?)?.toDouble(),
      unit: data['unit'] as String?,
      lastUpdated:
          (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'productName': productName,
      'category': category,
      'status': status.toFirestore(),
      'price': price,
      'unit': unit,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

class OpeningHours {
  final Map<String, String>
  schedule; // day -> hours (e.g., "Monday" -> "9:00 AM - 6:00 PM")
  final bool isOpen24Hours;
  final List<String>? specialNotes;

  const OpeningHours({
    required this.schedule,
    this.isOpen24Hours = false,
    this.specialNotes,
  });

  factory OpeningHours.fromFirestore(Map<String, dynamic> data) {
    return OpeningHours(
      schedule: Map<String, String>.from(data['schedule'] as Map? ?? {}),
      isOpen24Hours: data['isOpen24Hours'] as bool? ?? false,
      specialNotes: (data['specialNotes'] as List?)?.cast<String>(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'schedule': schedule,
      'isOpen24Hours': isOpen24Hours,
      'specialNotes': specialNotes,
    };
  }

  bool isOpenNow() {
    if (isOpen24Hours) return true;

    final now = DateTime.now();
    final dayName = _getDayName(now.weekday);
    final todayHours = schedule[dayName];

    if (todayHours == null || todayHours.toLowerCase() == 'closed') {
      return false;
    }

    // Simple parsing - could be enhanced
    return true;
  }

  String _getDayName(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[weekday - 1];
  }
}

class MarketplaceStore {
  final String id;
  final String name;
  final String description;
  final GeoPoint location;
  final String address;
  final String? phoneNumber;
  final String? email;
  final String? website;
  final List<String> categories; // e.g., ['fertilizer', 'seeds', 'pesticides']
  final List<ProductInventory> inventory;
  final OpeningHours? openingHours;
  final double? rating;
  final int? reviewCount;
  final List<String>? photoUrls;
  final String? ownerUserId;
  final DateTime createdAt;
  final DateTime lastUpdated;
  final Map<String, dynamic>? metadata; // For additional fields

  const MarketplaceStore({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.address,
    this.phoneNumber,
    this.email,
    this.website,
    required this.categories,
    required this.inventory,
    this.openingHours,
    this.rating,
    this.reviewCount,
    this.photoUrls,
    this.ownerUserId,
    required this.createdAt,
    required this.lastUpdated,
    this.metadata,
  });

  factory MarketplaceStore.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return MarketplaceStore(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      location: data['location'] as GeoPoint,
      address: data['address'] as String? ?? '',
      phoneNumber: data['phoneNumber'] as String?,
      email: data['email'] as String?,
      website: data['website'] as String?,
      categories: (data['categories'] as List?)?.cast<String>() ?? [],
      inventory:
          (data['inventory'] as List?)
              ?.map(
                (e) =>
                    ProductInventory.fromFirestore(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      openingHours: data['openingHours'] != null
          ? OpeningHours.fromFirestore(
              data['openingHours'] as Map<String, dynamic>,
            )
          : null,
      rating: (data['rating'] as num?)?.toDouble(),
      reviewCount: data['reviewCount'] as int?,
      photoUrls: (data['photoUrls'] as List?)?.cast<String>(),
      ownerUserId: data['ownerUserId'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastUpdated:
          (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'location': location,
      'address': address,
      'phoneNumber': phoneNumber,
      'email': email,
      'website': website,
      'categories': categories,
      'inventory': inventory.map((e) => e.toFirestore()).toList(),
      'openingHours': openingHours?.toFirestore(),
      'rating': rating,
      'reviewCount': reviewCount,
      'photoUrls': photoUrls,
      'ownerUserId': ownerUserId,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'metadata': metadata,
    };
  }

  double get latitude => location.latitude;
  double get longitude => location.longitude;
}

class RecentSearch {
  final String id;
  final String userId;
  final String query;
  final String? placeId;
  final String? category;
  final DateTime searchedAt;

  const RecentSearch({
    required this.id,
    required this.userId,
    required this.query,
    this.placeId,
    this.category,
    required this.searchedAt,
  });

  factory RecentSearch.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return RecentSearch(
      id: doc.id,
      userId: data['userId'] as String,
      query: data['query'] as String,
      placeId: data['placeId'] as String?,
      category: data['category'] as String?,
      searchedAt: (data['searchedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'query': query,
      'placeId': placeId,
      'category': category,
      'searchedAt': Timestamp.fromDate(searchedAt),
    };
  }
}

class FavoriteStore {
  final String id;
  final String userId;
  final String storeId;
  final String storeName;
  final DateTime addedAt;
  final String? notes;

  const FavoriteStore({
    required this.id,
    required this.userId,
    required this.storeId,
    required this.storeName,
    required this.addedAt,
    this.notes,
  });

  factory FavoriteStore.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return FavoriteStore(
      id: doc.id,
      userId: data['userId'] as String,
      storeId: data['storeId'] as String,
      storeName: data['storeName'] as String,
      addedAt: (data['addedAt'] as Timestamp).toDate(),
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'storeId': storeId,
      'storeName': storeName,
      'addedAt': Timestamp.fromDate(addedAt),
      'notes': notes,
    };
  }
}
