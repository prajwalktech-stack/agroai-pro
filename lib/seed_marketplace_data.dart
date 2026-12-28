import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'features/farmer/marketplace/data/marketplace_data_seeder.dart';

/// Data Seeding Script for Marketplace
///
/// Run this file to populate your Firestore database with sample stores
///
/// To run:
/// 1. Make sure Firebase is configured
/// 2. Run: flutter run -t lib/seed_marketplace_data.dart
/// 3. Wait for completion
/// 4. The app will show success message and exit

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const SeedDataApp());
}

class SeedDataApp extends StatefulWidget {
  const SeedDataApp({super.key});

  @override
  State<SeedDataApp> createState() => _SeedDataAppState();
}

class _SeedDataAppState extends State<SeedDataApp> {
  String _status = 'Initializing...';
  bool _isSeeding = false;
  bool _isComplete = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _seedData();
  }

  Future<void> _seedData() async {
    setState(() {
      _isSeeding = true;
      _status = 'Seeding marketplace stores...';
    });

    try {
      final seeder = MarketplaceDataSeeder();

      // You can customize the number of stores here
      setState(() => _status = 'Creating 30 sample stores...');
      await seeder.seedStores(count: 30);

      setState(() => _status = 'Simulating stock updates...');
      await seeder.simulateStockUpdates();

      setState(() {
        _isSeeding = false;
        _isComplete = true;
        _status = 'Successfully seeded marketplace data!';
      });
    } catch (e) {
      setState(() {
        _isSeeding = false;
        _error = e.toString();
        _status = 'Error seeding data';
      });
    }
  }

  Future<void> _clearData() async {
    setState(() {
      _isSeeding = true;
      _status = 'Clearing all stores...';
    });

    try {
      final seeder = MarketplaceDataSeeder();
      await seeder.clearAllStores();

      setState(() {
        _isSeeding = false;
        _status = 'All stores cleared';
      });
    } catch (e) {
      setState(() {
        _isSeeding = false;
        _error = e.toString();
        _status = 'Error clearing data';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Marketplace Data Seeder'),
          backgroundColor: Colors.green,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isSeeding)
                  const CircularProgressIndicator()
                else if (_isComplete)
                  const Icon(Icons.check_circle, color: Colors.green, size: 80)
                else if (_error != null)
                  const Icon(Icons.error, color: Colors.red, size: 80),

                const SizedBox(height: 24),

                Text(
                  _status,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),

                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Error: $_error',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],

                const SizedBox(height: 48),

                if (!_isSeeding) ...[
                  ElevatedButton.icon(
                    onPressed: _seedData,
                    icon: const Icon(Icons.add),
                    label: const Text('Seed More Data'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(200, 48),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Confirm Clear'),
                          content: const Text(
                            'Are you sure you want to clear all marketplace stores? '
                            'This action cannot be undone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              child: const Text('Clear All'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true && mounted) {
                        _clearData();
                      }
                    },
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Clear All Stores'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      minimumSize: const Size(200, 48),
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                const Text(
                  'Instructions:\n'
                  '1. Seed data to add 30 sample stores\n'
                  '2. Open the main app to see results\n'
                  '3. Use "Clear All" to reset database',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
