import 'dart:math';
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';

/// Sample data seeder for marketplace stores
/// This script creates sample agricultural stores in Firestore for testing
/// Run this once to populate your database with realistic test data
///
/// IMPORTANT: This is for DEVELOPMENT/TESTING only!
/// In production, stores should be added by:
/// 1. Store owners through an admin panel
/// 2. Manual entry in Firebase console
/// 3. Bulk import from external data sources

class MarketplaceDataSeeder {
  final FirebaseFirestore firestore;

  MarketplaceDataSeeder({FirebaseFirestore? firestore})
    : firestore = firestore ?? FirebaseFirestore.instance;

  // Sample locations around India (you can customize these)
  final List<Map<String, dynamic>> _locations = [
    {
      'lat': 17.385044,
      'lon': 78.486671,
      'city': 'Hyderabad',
      'state': 'Telangana',
    },
    {
      'lat': 12.971599,
      'lon': 77.594566,
      'city': 'Bangalore',
      'state': 'Karnataka',
    },
    {'lat': 28.704059, 'lon': 77.102493, 'city': 'Delhi', 'state': 'Delhi'},
    {
      'lat': 19.075984,
      'lon': 72.877656,
      'city': 'Mumbai',
      'state': 'Maharashtra',
    },
    {
      'lat': 13.082680,
      'lon': 80.270721,
      'city': 'Chennai',
      'state': 'Tamil Nadu',
    },
    {
      'lat': 22.572646,
      'lon': 88.363895,
      'city': 'Kolkata',
      'state': 'West Bengal',
    },
    {
      'lat': 23.022505,
      'lon': 72.571362,
      'city': 'Ahmedabad',
      'state': 'Gujarat',
    },
    {
      'lat': 18.520430,
      'lon': 73.856744,
      'city': 'Pune',
      'state': 'Maharashtra',
    },
  ];

  final List<String> _storeTypes = [
    'Agro Center',
    'Agricultural Store',
    'Farm Supplies',
    'Kisan Seva Kendra',
    'Krishi Bhavan',
    'Seed & Fertilizer Shop',
    'Agricultural Cooperative',
    'Farmer\'s Choice',
  ];

  final List<String> _storeNames = [
    'GreenGrow',
    'Harvest King',
    'Krishna',
    'Farmers First',
    'AgriPro',
    'Golden Harvest',
    'Bharat Krishi',
    'Green Valley',
    'Modern Agro',
    'Rural Pride',
  ];

  final Map<String, List<Map<String, dynamic>>> _productsByCategory = {
    'fertilizer': [
      {'name': 'Urea', 'price': 300, 'unit': 'kg'},
      {
        'name': 'DAP (Di-Ammonium Phosphate)',
        'price': 1350,
        'unit': '50kg bag',
      },
      {'name': 'NPK 19:19:19', 'price': 800, 'unit': 'kg'},
      {'name': 'Super Phosphate', 'price': 450, 'unit': 'kg'},
      {'name': 'Potash (MOP)', 'price': 500, 'unit': 'kg'},
      {'name': 'Zinc Sulphate', 'price': 120, 'unit': 'kg'},
      {'name': 'Organic Compost', 'price': 350, 'unit': '50kg bag'},
    ],
    'pesticide': [
      {'name': 'Glyphosate', 'price': 450, 'unit': 'liter'},
      {'name': 'Chlorpyrifos', 'price': 520, 'unit': 'liter'},
      {'name': 'Imidacloprid', 'price': 380, 'unit': 'liter'},
      {'name': 'Cypermethrin', 'price': 420, 'unit': 'liter'},
      {'name': 'Mancozeb', 'price': 280, 'unit': 'kg'},
      {'name': 'Carbendazim', 'price': 350, 'unit': 'liter'},
      {'name': 'Neem Oil', 'price': 200, 'unit': 'liter'},
    ],
    'seed': [
      {'name': 'Hybrid Rice Seeds', 'price': 800, 'unit': 'kg'},
      {'name': 'Wheat Seeds (HD-2967)', 'price': 40, 'unit': 'kg'},
      {'name': 'Maize Seeds', 'price': 300, 'unit': 'kg'},
      {'name': 'Cotton Seeds (Bt)', 'price': 900, 'unit': 'packet'},
      {'name': 'Tomato Seeds', 'price': 500, 'unit': 'packet'},
      {'name': 'Onion Seeds', 'price': 3000, 'unit': 'kg'},
      {'name': 'Soybean Seeds', 'price': 80, 'unit': 'kg'},
    ],
    'equipment': [
      {'name': 'Sprayer (Manual)', 'price': 1500, 'unit': 'piece'},
      {'name': 'Sprayer (Battery)', 'price': 3500, 'unit': 'piece'},
      {'name': 'Weeder', 'price': 800, 'unit': 'piece'},
      {'name': 'Pruning Shears', 'price': 350, 'unit': 'piece'},
      {'name': 'Watering Can', 'price': 250, 'unit': 'piece'},
      {'name': 'Garden Hose', 'price': 600, 'unit': 'piece'},
    ],
    'tools': [
      {'name': 'Sickle', 'price': 150, 'unit': 'piece'},
      {'name': 'Spade', 'price': 400, 'unit': 'piece'},
      {'name': 'Fork', 'price': 350, 'unit': 'piece'},
      {'name': 'Rake', 'price': 300, 'unit': 'piece'},
      {'name': 'Hoe', 'price': 250, 'unit': 'piece'},
    ],
  };

  final List<String> _stockStatuses = ['inStock', 'low', 'unavailable'];

  final Map<int, String> _weekDayNames = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  /// Seed the database with sample stores
  Future<void> seedStores({int count = 20}) async {
    developer.log('🌱 Starting to seed $count sample stores...');

    final random = Random();
    final batch = firestore.batch();

    for (int i = 0; i < count; i++) {
      final store = _generateRandomStore(random, i);
      final docRef = firestore.collection('marketplace_stores').doc();
      batch.set(docRef, store);
    }

    await batch.commit();
    developer.log('✅ Successfully seeded $count stores!');
  }

  Map<String, dynamic> _generateRandomStore(Random random, int index) {
    final location = _locations[random.nextInt(_locations.length)];

    // Add random offset to location (within ~5km radius)
    final latOffset = (random.nextDouble() - 0.5) * 0.09; // ~5km
    final lonOffset = (random.nextDouble() - 0.5) * 0.09;

    final storeName = _storeNames[random.nextInt(_storeNames.length)];
    final storeType = _storeTypes[random.nextInt(_storeTypes.length)];
    final fullName = '$storeName $storeType';

    // Select 2-4 random categories
    final categories = _productsByCategory.keys.toList()..shuffle(random);
    final selectedCategories = categories.take(2 + random.nextInt(3)).toList();

    // Generate inventory
    final inventory = <Map<String, dynamic>>[];
    for (final category in selectedCategories) {
      final products = _productsByCategory[category]!;
      final numProducts = 3 + random.nextInt(5); // 3-7 products per category

      final selectedProducts = List.from(products)..shuffle(random);

      for (int j = 0; j < numProducts && j < selectedProducts.length; j++) {
        final product = selectedProducts[j];
        final status = _stockStatuses[random.nextInt(_stockStatuses.length)];

        inventory.add({
          'productId': '${category}_${j}_$index',
          'productName': product['name'],
          'category': category,
          'status': status,
          'price': product['price'],
          'unit': product['unit'],
          'lastUpdated': Timestamp.now(),
        });
      }
    }

    // Generate opening hours
    final openingHours = _generateOpeningHours(random);

    // Generate rating
    final rating = 3.0 + random.nextDouble() * 2.0; // 3.0 - 5.0
    final reviewCount = 10 + random.nextInt(200); // 10 - 210

    final descriptions = [
      'Trusted supplier of quality agricultural products since ${1990 + random.nextInt(30)}',
      'Your one-stop shop for all farming needs',
      'Premium quality fertilizers, seeds, and pesticides',
      'Serving farmers with dedication and expertise',
      'Authorized dealer of leading agricultural brands',
      'Best prices guaranteed on all agricultural supplies',
      'Expert advice and quality products for better yields',
    ];

    return {
      'name': fullName,
      'description': descriptions[random.nextInt(descriptions.length)],
      'location': GeoPoint(
        location['lat'] + latOffset,
        location['lon'] + lonOffset,
      ),
      'address':
          'Near ${_generateLandmark(random)}, ${location['city']}, ${location['state']}',
      'phoneNumber': '+91 ${7000000000 + random.nextInt(2999999999)}',
      'email': '${storeName.toLowerCase().replaceAll(' ', '')}@example.com',
      'categories': selectedCategories,
      'inventory': inventory,
      'openingHours': openingHours,
      'rating': double.parse(rating.toStringAsFixed(1)),
      'reviewCount': reviewCount,
      'photoUrls': [],
      'createdAt': Timestamp.now(),
      'lastUpdated': Timestamp.now(),
      'metadata': {
        'verified': random.nextBool(),
        'featured': random.nextDouble() > 0.8,
      },
    };
  }

  Map<String, dynamic> _generateOpeningHours(Random random) {
    final openTime = '${8 + random.nextInt(2)}:00 AM'; // 8-9 AM
    final closeTime = '${5 + random.nextInt(3)}:00 PM'; // 5-7 PM

    final schedule = <String, String>{};
    for (int day = 1; day <= 7; day++) {
      if (day == 7 && random.nextDouble() > 0.5) {
        schedule[_weekDayNames[day]!] = 'Closed';
      } else if (day == 6 && random.nextDouble() > 0.7) {
        schedule[_weekDayNames[day]!] = '$openTime - 2:00 PM';
      } else {
        schedule[_weekDayNames[day]!] = '$openTime - $closeTime';
      }
    }

    return {
      'schedule': schedule,
      'isOpen24Hours': false,
      'specialNotes': random.nextDouble() > 0.8
          ? ['Closed on public holidays', 'Lunch break 1-2 PM']
          : null,
    };
  }

  String _generateLandmark(Random random) {
    final landmarks = [
      'Bus Stand',
      'Railway Station',
      'Main Market',
      'Post Office',
      'Bank Square',
      'Village Center',
      'Highway',
      'Temple',
      'School',
      'Hospital',
    ];
    return landmarks[random.nextInt(landmarks.length)];
  }

  /// Clear all stores (use with caution!)
  Future<void> clearAllStores() async {
    developer.log('⚠️ Clearing all stores from database...');

    final snapshot = await firestore.collection('marketplace_stores').get();
    final batch = firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
    developer.log('✅ All stores cleared!');
  }

  /// Update stock status randomly (simulates real-time updates)
  Future<void> simulateStockUpdates() async {
    developer.log('🔄 Simulating stock updates...');

    final snapshot = await firestore
        .collection('marketplace_stores')
        .limit(10)
        .get();
    final random = Random();

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final inventory = List<Map<String, dynamic>>.from(
        data['inventory'] ?? [],
      );

      if (inventory.isEmpty) continue;

      // Update 1-3 random products
      final numUpdates = 1 + random.nextInt(3);
      for (int i = 0; i < numUpdates && i < inventory.length; i++) {
        final productIndex = random.nextInt(inventory.length);
        inventory[productIndex]['status'] =
            _stockStatuses[random.nextInt(_stockStatuses.length)];
        inventory[productIndex]['lastUpdated'] = Timestamp.now();
      }

      await doc.reference.update({
        'inventory': inventory,
        'lastUpdated': Timestamp.now(),
      });
    }

    developer.log('✅ Stock updates completed!');
  }
}

/// Example usage:
///
/// ```dart
/// // In your main.dart or a separate script:
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await Firebase.initializeApp();
///
///   final seeder = MarketplaceDataSeeder();
///
///   // Seed 30 stores
///   await seeder.seedStores(count: 30);
///
///   // Simulate stock updates
///   await seeder.simulateStockUpdates();
/// }
/// ```
