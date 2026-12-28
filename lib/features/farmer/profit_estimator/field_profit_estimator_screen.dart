// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/translation/translation_mixin.dart';

class FieldProfitEstimatorScreen extends StatefulWidget {
  const FieldProfitEstimatorScreen({super.key});

  @override
  State<FieldProfitEstimatorScreen> createState() =>
      _FieldProfitEstimatorScreenState();
}

class _FieldProfitEstimatorScreenState extends State<FieldProfitEstimatorScreen>
    with TranslationMixin {
  // Field details
  final TextEditingController _fieldAreaController = TextEditingController();
  String _selectedCrop = 'Rice';
  String _selectedSeason = 'Kharif';

  // Revenue section
  final TextEditingController _expectedYieldController =
      TextEditingController();
  final TextEditingController _sellingPriceController = TextEditingController();

  // Cost sections
  final TextEditingController _seedCostController = TextEditingController();
  final TextEditingController _fertilizerCostController =
      TextEditingController();
  final TextEditingController _pesticideCostController =
      TextEditingController();
  final TextEditingController _irrigationCostController =
      TextEditingController();
  final TextEditingController _laborCostController = TextEditingController();
  final TextEditingController _equipmentCostController =
      TextEditingController();
  final TextEditingController _otherCostController = TextEditingController();

  // All crops with average data (in INR per acre) - Based on Indian farming standards
  final Map<String, CropData> _cropDatabase = {
    // FRUITS
    'Apple': CropData(
      emoji: '🍎',
      avgYieldPerAcre: 40.0,
      avgSellingPrice: 5000.0,
      avgSeedCost: 15000.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 3000.0,
      avgLaborCost: 8000.0,
      avgEquipmentCost: 4000.0,
    ),
    'Banana': CropData(
      emoji: '�',
      avgYieldPerAcre: 160.0,
      avgSellingPrice: 800.0,
      avgSeedCost: 8000.0,
      avgFertilizerCost: 5000.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 4500.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 3500.0,
    ),
    'Peach': CropData(
      emoji: '🍑',
      avgYieldPerAcre: 35.0,
      avgSellingPrice: 4500.0,
      avgSeedCost: 12000.0,
      avgFertilizerCost: 3500.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 2800.0,
      avgLaborCost: 7500.0,
      avgEquipmentCost: 3500.0,
    ),
    'Pear': CropData(
      emoji: '🍐',
      avgYieldPerAcre: 38.0,
      avgSellingPrice: 4200.0,
      avgSeedCost: 13000.0,
      avgFertilizerCost: 3800.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 2900.0,
      avgLaborCost: 7800.0,
      avgEquipmentCost: 3600.0,
    ),
    'Citrus': CropData(
      emoji: '🍊',
      avgYieldPerAcre: 50.0,
      avgSellingPrice: 3500.0,
      avgSeedCost: 10000.0,
      avgFertilizerCost: 4200.0,
      avgPesticideCost: 3400.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 8500.0,
      avgEquipmentCost: 3800.0,
    ),
    'Lemon': CropData(
      emoji: '🍋',
      avgYieldPerAcre: 45.0,
      avgSellingPrice: 3000.0,
      avgSeedCost: 9000.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 3000.0,
      avgLaborCost: 8200.0,
      avgEquipmentCost: 3500.0,
    ),
    'Sweet Orange': CropData(
      emoji: '🍊',
      avgYieldPerAcre: 52.0,
      avgSellingPrice: 3200.0,
      avgSeedCost: 10500.0,
      avgFertilizerCost: 4300.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 3300.0,
      avgLaborCost: 8600.0,
      avgEquipmentCost: 3900.0,
    ),
    'Mandarin Orange': CropData(
      emoji: '🍊',
      avgYieldPerAcre: 48.0,
      avgSellingPrice: 3800.0,
      avgSeedCost: 11000.0,
      avgFertilizerCost: 4100.0,
      avgPesticideCost: 3300.0,
      avgIrrigationCost: 3100.0,
      avgLaborCost: 8400.0,
      avgEquipmentCost: 3700.0,
    ),
    'Grape': CropData(
      emoji: '🍇',
      avgYieldPerAcre: 55.0,
      avgSellingPrice: 4500.0,
      avgSeedCost: 14000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 4500.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 5000.0,
    ),
    'Wine Grapes': CropData(
      emoji: '🍇',
      avgYieldPerAcre: 50.0,
      avgSellingPrice: 5000.0,
      avgSeedCost: 15000.0,
      avgFertilizerCost: 5800.0,
      avgPesticideCost: 4800.0,
      avgIrrigationCost: 4200.0,
      avgLaborCost: 13000.0,
      avgEquipmentCost: 5500.0,
    ),
    'Mango': CropData(
      emoji: '🥭',
      avgYieldPerAcre: 60.0,
      avgSellingPrice: 4000.0,
      avgSeedCost: 12000.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3800.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 9500.0,
      avgEquipmentCost: 4200.0,
    ),
    'Melon': CropData(
      emoji: '�',
      avgYieldPerAcre: 70.0,
      avgSellingPrice: 2000.0,
      avgSeedCost: 2500.0,
      avgFertilizerCost: 3500.0,
      avgPesticideCost: 2800.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 8500.0,
      avgEquipmentCost: 3200.0,
    ),
    'Watermelon': CropData(
      emoji: '🍉',
      avgYieldPerAcre: 90.0,
      avgSellingPrice: 1500.0,
      avgSeedCost: 2000.0,
      avgFertilizerCost: 3200.0,
      avgPesticideCost: 2500.0,
      avgIrrigationCost: 3800.0,
      avgLaborCost: 8000.0,
      avgEquipmentCost: 3000.0,
    ),
    'Papaya': CropData(
      emoji: '🥭',
      avgYieldPerAcre: 120.0,
      avgSellingPrice: 1200.0,
      avgSeedCost: 3500.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 9000.0,
      avgEquipmentCost: 3500.0,
    ),
    'Dragon Fruit': CropData(
      emoji: '🐉',
      avgYieldPerAcre: 65.0,
      avgSellingPrice: 8000.0,
      avgSeedCost: 20000.0,
      avgFertilizerCost: 6000.0,
      avgPesticideCost: 4500.0,
      avgIrrigationCost: 4500.0,
      avgLaborCost: 15000.0,
      avgEquipmentCost: 6000.0,
    ),
    'Guava': CropData(
      emoji: '🥝',
      avgYieldPerAcre: 70.0,
      avgSellingPrice: 2500.0,
      avgSeedCost: 8000.0,
      avgFertilizerCost: 3800.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 8800.0,
      avgEquipmentCost: 3500.0,
    ),
    'Strawberry': CropData(
      emoji: '🍓',
      avgYieldPerAcre: 50.0,
      avgSellingPrice: 12000.0,
      avgSeedCost: 25000.0,
      avgFertilizerCost: 8000.0,
      avgPesticideCost: 6000.0,
      avgIrrigationCost: 5000.0,
      avgLaborCost: 20000.0,
      avgEquipmentCost: 8000.0,
    ),
    'Currant': CropData(
      emoji: '🫐',
      avgYieldPerAcre: 30.0,
      avgSellingPrice: 10000.0,
      avgSeedCost: 18000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 4500.0,
      avgIrrigationCost: 3800.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 5000.0,
    ),
    'Cherry': CropData(
      emoji: '🍒',
      avgYieldPerAcre: 25.0,
      avgSellingPrice: 15000.0,
      avgSeedCost: 22000.0,
      avgFertilizerCost: 6000.0,
      avgPesticideCost: 5000.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 14000.0,
      avgEquipmentCost: 6000.0,
    ),
    'Apricot': CropData(
      emoji: '🍑',
      avgYieldPerAcre: 32.0,
      avgSellingPrice: 6000.0,
      avgSeedCost: 14000.0,
      avgFertilizerCost: 4200.0,
      avgPesticideCost: 3600.0,
      avgIrrigationCost: 3000.0,
      avgLaborCost: 8500.0,
      avgEquipmentCost: 4000.0,
    ),
    'Pineapple': CropData(
      emoji: '🍍',
      avgYieldPerAcre: 100.0,
      avgSellingPrice: 2500.0,
      avgSeedCost: 10000.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 4000.0,
    ),
    'Sapota': CropData(
      emoji: '🥝',
      avgYieldPerAcre: 80.0,
      avgSellingPrice: 3000.0,
      avgSeedCost: 9000.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 9000.0,
      avgEquipmentCost: 3800.0,
    ),
    'Custard Apple': CropData(
      emoji: '🍏',
      avgYieldPerAcre: 60.0,
      avgSellingPrice: 4500.0,
      avgSeedCost: 11000.0,
      avgFertilizerCost: 4200.0,
      avgPesticideCost: 3400.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 9200.0,
      avgEquipmentCost: 4000.0,
    ),
    'Pomegranate': CropData(
      emoji: '❤️',
      avgYieldPerAcre: 50.0,
      avgSellingPrice: 6000.0,
      avgSeedCost: 13000.0,
      avgFertilizerCost: 5000.0,
      avgPesticideCost: 4200.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 11000.0,
      avgEquipmentCost: 4500.0,
    ),

    // VEGETABLES
    'Brinjal': CropData(
      emoji: '🍆',
      avgYieldPerAcre: 75.0,
      avgSellingPrice: 1800.0,
      avgSeedCost: 2500.0,
      avgFertilizerCost: 4200.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 3500.0,
    ),
    'Cabbage': CropData(
      emoji: '🥬',
      avgYieldPerAcre: 90.0,
      avgSellingPrice: 1200.0,
      avgSeedCost: 2000.0,
      avgFertilizerCost: 3800.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 9500.0,
      avgEquipmentCost: 3200.0,
    ),
    'Carrot': CropData(
      emoji: '🥕',
      avgYieldPerAcre: 70.0,
      avgSellingPrice: 1500.0,
      avgSeedCost: 2200.0,
      avgFertilizerCost: 3500.0,
      avgPesticideCost: 2800.0,
      avgIrrigationCost: 3000.0,
      avgLaborCost: 9000.0,
      avgEquipmentCost: 3000.0,
    ),
    'Cauliflower': CropData(
      emoji: '🥦',
      avgYieldPerAcre: 85.0,
      avgSellingPrice: 1400.0,
      avgSeedCost: 2300.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 3300.0,
      avgLaborCost: 9800.0,
      avgEquipmentCost: 3300.0,
    ),
    'Cucumber': CropData(
      emoji: '🥒',
      avgYieldPerAcre: 80.0,
      avgSellingPrice: 1600.0,
      avgSeedCost: 2400.0,
      avgFertilizerCost: 3600.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 9500.0,
      avgEquipmentCost: 3200.0,
    ),
    'Zucchini': CropData(
      emoji: '🥒',
      avgYieldPerAcre: 75.0,
      avgSellingPrice: 1700.0,
      avgSeedCost: 2600.0,
      avgFertilizerCost: 3700.0,
      avgPesticideCost: 3100.0,
      avgIrrigationCost: 3400.0,
      avgLaborCost: 9600.0,
      avgEquipmentCost: 3300.0,
    ),
    'Tomato': CropData(
      emoji: '🍅',
      avgYieldPerAcre: 80.0,
      avgSellingPrice: 1500.0,
      avgSeedCost: 3000.0,
      avgFertilizerCost: 5000.0,
      avgPesticideCost: 4000.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 3500.0,
    ),
    'Bitter Gourd': CropData(
      emoji: '🌶️',
      avgYieldPerAcre: 65.0,
      avgSellingPrice: 2000.0,
      avgSeedCost: 2800.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3400.0,
      avgIrrigationCost: 3600.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 3400.0,
    ),
    'Green Chilli': CropData(
      emoji: '🌶️',
      avgYieldPerAcre: 50.0,
      avgSellingPrice: 3500.0,
      avgSeedCost: 3200.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3800.0,
      avgIrrigationCost: 3800.0,
      avgLaborCost: 11000.0,
      avgEquipmentCost: 3800.0,
    ),
    'Capsicum': CropData(
      emoji: '🫑',
      avgYieldPerAcre: 60.0,
      avgSellingPrice: 4000.0,
      avgSeedCost: 4000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 4500.0,
      avgIrrigationCost: 4200.0,
      avgLaborCost: 13000.0,
      avgEquipmentCost: 4500.0,
    ),
    'Onion': CropData(
      emoji: '🧅',
      avgYieldPerAcre: 60.0,
      avgSellingPrice: 1800.0,
      avgSeedCost: 2500.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 9000.0,
      avgEquipmentCost: 3000.0,
    ),
    'Okra': CropData(
      emoji: '🥒',
      avgYieldPerAcre: 55.0,
      avgSellingPrice: 2200.0,
      avgSeedCost: 2600.0,
      avgFertilizerCost: 3800.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 3400.0,
      avgLaborCost: 9800.0,
      avgEquipmentCost: 3300.0,
    ),
    'Pumpkin': CropData(
      emoji: '🎃',
      avgYieldPerAcre: 95.0,
      avgSellingPrice: 1000.0,
      avgSeedCost: 1800.0,
      avgFertilizerCost: 3200.0,
      avgPesticideCost: 2600.0,
      avgIrrigationCost: 3000.0,
      avgLaborCost: 8500.0,
      avgEquipmentCost: 2800.0,
    ),
    'Sugar Beet': CropData(
      emoji: '🥬',
      avgYieldPerAcre: 110.0,
      avgSellingPrice: 800.0,
      avgSeedCost: 2200.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 9500.0,
      avgEquipmentCost: 3500.0,
    ),

    // CASH CROPS
    'Coffee': CropData(
      emoji: '☕',
      avgYieldPerAcre: 8.0,
      avgSellingPrice: 25000.0,
      avgSeedCost: 18000.0,
      avgFertilizerCost: 6000.0,
      avgPesticideCost: 5000.0,
      avgIrrigationCost: 4500.0,
      avgLaborCost: 14000.0,
      avgEquipmentCost: 6000.0,
    ),
    'Cotton': CropData(
      emoji: '🧶',
      avgYieldPerAcre: 8.0,
      avgSellingPrice: 6500.0,
      avgSeedCost: 2500.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 3000.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 4000.0,
    ),
    'Tobacco': CropData(
      emoji: '🍂',
      avgYieldPerAcre: 6.0,
      avgSellingPrice: 15000.0,
      avgSeedCost: 8000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 4500.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 5000.0,
    ),
    'Sugarcane': CropData(
      emoji: '🎋',
      avgYieldPerAcre: 120.0,
      avgSellingPrice: 350.0,
      avgSeedCost: 8000.0,
      avgFertilizerCost: 6000.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 5000.0,
      avgLaborCost: 15000.0,
      avgEquipmentCost: 5000.0,
    ),
    'Ratoon Sugarcane': CropData(
      emoji: '🎋',
      avgYieldPerAcre: 100.0,
      avgSellingPrice: 350.0,
      avgSeedCost: 3000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 2800.0,
      avgIrrigationCost: 4800.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 4500.0,
    ),
    'Peanut (Groundnut)': CropData(
      emoji: '🥜',
      avgYieldPerAcre: 18.0,
      avgSellingPrice: 5500.0,
      avgSeedCost: 4500.0,
      avgFertilizerCost: 3200.0,
      avgPesticideCost: 2800.0,
      avgIrrigationCost: 2800.0,
      avgLaborCost: 8500.0,
      avgEquipmentCost: 3200.0,
    ),
    'Pistachio': CropData(
      emoji: '🌰',
      avgYieldPerAcre: 12.0,
      avgSellingPrice: 40000.0,
      avgSeedCost: 30000.0,
      avgFertilizerCost: 8000.0,
      avgPesticideCost: 6000.0,
      avgIrrigationCost: 5000.0,
      avgLaborCost: 16000.0,
      avgEquipmentCost: 7000.0,
    ),
    'Cashew': CropData(
      emoji: '�',
      avgYieldPerAcre: 15.0,
      avgSellingPrice: 18000.0,
      avgSeedCost: 12000.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3800.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 4500.0,
    ),
    'Olive': CropData(
      emoji: '🫒',
      avgYieldPerAcre: 20.0,
      avgSellingPrice: 12000.0,
      avgSeedCost: 15000.0,
      avgFertilizerCost: 5000.0,
      avgPesticideCost: 4000.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 11000.0,
      avgEquipmentCost: 5000.0,
    ),

    // SPICES
    'Ginger': CropData(
      emoji: '🫚',
      avgYieldPerAcre: 50.0,
      avgSellingPrice: 4000.0,
      avgSeedCost: 12000.0,
      avgFertilizerCost: 5000.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 11000.0,
      avgEquipmentCost: 4000.0,
    ),
    'Turmeric': CropData(
      emoji: '🟧',
      avgYieldPerAcre: 55.0,
      avgSellingPrice: 3500.0,
      avgSeedCost: 10000.0,
      avgFertilizerCost: 4800.0,
      avgPesticideCost: 3300.0,
      avgIrrigationCost: 3800.0,
      avgLaborCost: 10500.0,
      avgEquipmentCost: 3800.0,
    ),
    'Cumin': CropData(
      emoji: '🌿',
      avgYieldPerAcre: 4.0,
      avgSellingPrice: 35000.0,
      avgSeedCost: 6000.0,
      avgFertilizerCost: 3500.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 2500.0,
      avgLaborCost: 7500.0,
      avgEquipmentCost: 3000.0,
    ),
    'Coriander': CropData(
      emoji: '🌿',
      avgYieldPerAcre: 6.0,
      avgSellingPrice: 20000.0,
      avgSeedCost: 4000.0,
      avgFertilizerCost: 3000.0,
      avgPesticideCost: 2500.0,
      avgIrrigationCost: 2300.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2800.0,
    ),
    'Garlic': CropData(
      emoji: '🧄',
      avgYieldPerAcre: 35.0,
      avgSellingPrice: 4500.0,
      avgSeedCost: 8000.0,
      avgFertilizerCost: 4000.0,
      avgPesticideCost: 3200.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 9500.0,
      avgEquipmentCost: 3500.0,
    ),
    'Dry Chilli': CropData(
      emoji: '🌶️',
      avgYieldPerAcre: 8.0,
      avgSellingPrice: 12000.0,
      avgSeedCost: 4500.0,
      avgFertilizerCost: 4200.0,
      avgPesticideCost: 3600.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 3800.0,
    ),

    // OIL SEEDS
    'Mustard': CropData(
      emoji: '🌱',
      avgYieldPerAcre: 10.0,
      avgSellingPrice: 6000.0,
      avgSeedCost: 2000.0,
      avgFertilizerCost: 2800.0,
      avgPesticideCost: 2200.0,
      avgIrrigationCost: 2000.0,
      avgLaborCost: 6500.0,
      avgEquipmentCost: 2500.0,
    ),
    'Groundnut': CropData(
      emoji: '🥜',
      avgYieldPerAcre: 16.0,
      avgSellingPrice: 5000.0,
      avgSeedCost: 4000.0,
      avgFertilizerCost: 3000.0,
      avgPesticideCost: 2600.0,
      avgIrrigationCost: 2600.0,
      avgLaborCost: 8000.0,
      avgEquipmentCost: 3000.0,
    ),
    'Sesame': CropData(
      emoji: '�',
      avgYieldPerAcre: 4.0,
      avgSellingPrice: 15000.0,
      avgSeedCost: 2500.0,
      avgFertilizerCost: 2500.0,
      avgPesticideCost: 2000.0,
      avgIrrigationCost: 1800.0,
      avgLaborCost: 6000.0,
      avgEquipmentCost: 2200.0,
    ),
    'Castor': CropData(
      emoji: '🪵',
      avgYieldPerAcre: 12.0,
      avgSellingPrice: 6500.0,
      avgSeedCost: 3000.0,
      avgFertilizerCost: 2800.0,
      avgPesticideCost: 2400.0,
      avgIrrigationCost: 2200.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2800.0,
    ),

    // CEREALS
    'Barley': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 22.0,
      avgSellingPrice: 2000.0,
      avgSeedCost: 1400.0,
      avgFertilizerCost: 2800.0,
      avgPesticideCost: 1800.0,
      avgIrrigationCost: 2000.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2500.0,
    ),
    'Wheat': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 20.0,
      avgSellingPrice: 2200.0,
      avgSeedCost: 1200.0,
      avgFertilizerCost: 3000.0,
      avgPesticideCost: 1800.0,
      avgIrrigationCost: 2000.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2500.0,
    ),
    'Rice': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 24.0,
      avgSellingPrice: 2500.0,
      avgSeedCost: 1500.0,
      avgFertilizerCost: 3500.0,
      avgPesticideCost: 2000.0,
      avgIrrigationCost: 2500.0,
      avgLaborCost: 8000.0,
      avgEquipmentCost: 3000.0,
    ),
    'Paddy': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 25.0,
      avgSellingPrice: 2400.0,
      avgSeedCost: 1600.0,
      avgFertilizerCost: 3600.0,
      avgPesticideCost: 2100.0,
      avgIrrigationCost: 2600.0,
      avgLaborCost: 8200.0,
      avgEquipmentCost: 3100.0,
    ),
    'Maize': CropData(
      emoji: '🌽',
      avgYieldPerAcre: 28.0,
      avgSellingPrice: 1800.0,
      avgSeedCost: 1800.0,
      avgFertilizerCost: 3200.0,
      avgPesticideCost: 2200.0,
      avgIrrigationCost: 2200.0,
      avgLaborCost: 7500.0,
      avgEquipmentCost: 3200.0,
    ),
    'Millet': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 18.0,
      avgSellingPrice: 2800.0,
      avgSeedCost: 1200.0,
      avgFertilizerCost: 2500.0,
      avgPesticideCost: 1600.0,
      avgIrrigationCost: 1800.0,
      avgLaborCost: 6500.0,
      avgEquipmentCost: 2300.0,
    ),
    'Bajra': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 20.0,
      avgSellingPrice: 2600.0,
      avgSeedCost: 1300.0,
      avgFertilizerCost: 2600.0,
      avgPesticideCost: 1700.0,
      avgIrrigationCost: 1900.0,
      avgLaborCost: 6800.0,
      avgEquipmentCost: 2400.0,
    ),
    'Jowar': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 22.0,
      avgSellingPrice: 2400.0,
      avgSeedCost: 1400.0,
      avgFertilizerCost: 2700.0,
      avgPesticideCost: 1800.0,
      avgIrrigationCost: 2000.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2500.0,
    ),
    'Sorghum': CropData(
      emoji: '🌾',
      avgYieldPerAcre: 21.0,
      avgSellingPrice: 2500.0,
      avgSeedCost: 1500.0,
      avgFertilizerCost: 2800.0,
      avgPesticideCost: 1900.0,
      avgIrrigationCost: 2100.0,
      avgLaborCost: 7200.0,
      avgEquipmentCost: 2600.0,
    ),
    'Potato': CropData(
      emoji: '🥔',
      avgYieldPerAcre: 100.0,
      avgSellingPrice: 1200.0,
      avgSeedCost: 15000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 3500.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 4000.0,
    ),
    'Sweet Potato': CropData(
      emoji: '🍠',
      avgYieldPerAcre: 80.0,
      avgSellingPrice: 1500.0,
      avgSeedCost: 12000.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3000.0,
      avgIrrigationCost: 3200.0,
      avgLaborCost: 9000.0,
      avgEquipmentCost: 3500.0,
    ),

    // PULSES
    'Pea': CropData(
      emoji: '🫛',
      avgYieldPerAcre: 12.0,
      avgSellingPrice: 5500.0,
      avgSeedCost: 3500.0,
      avgFertilizerCost: 2500.0,
      avgPesticideCost: 2000.0,
      avgIrrigationCost: 2200.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2800.0,
    ),
    'Green Pea': CropData(
      emoji: '🫛',
      avgYieldPerAcre: 14.0,
      avgSellingPrice: 5000.0,
      avgSeedCost: 3800.0,
      avgFertilizerCost: 2600.0,
      avgPesticideCost: 2100.0,
      avgIrrigationCost: 2300.0,
      avgLaborCost: 7200.0,
      avgEquipmentCost: 2900.0,
    ),
    'Red Gram': CropData(
      emoji: '🫛',
      avgYieldPerAcre: 10.0,
      avgSellingPrice: 7500.0,
      avgSeedCost: 3000.0,
      avgFertilizerCost: 2800.0,
      avgPesticideCost: 2200.0,
      avgIrrigationCost: 2000.0,
      avgLaborCost: 7500.0,
      avgEquipmentCost: 2800.0,
    ),
    'Pigeon Pea': CropData(
      emoji: '🫛',
      avgYieldPerAcre: 9.0,
      avgSellingPrice: 8000.0,
      avgSeedCost: 2800.0,
      avgFertilizerCost: 2700.0,
      avgPesticideCost: 2100.0,
      avgIrrigationCost: 1900.0,
      avgLaborCost: 7300.0,
      avgEquipmentCost: 2700.0,
    ),
    'Black Gram': CropData(
      emoji: '⚫',
      avgYieldPerAcre: 6.0,
      avgSellingPrice: 9000.0,
      avgSeedCost: 3200.0,
      avgFertilizerCost: 2400.0,
      avgPesticideCost: 2000.0,
      avgIrrigationCost: 1800.0,
      avgLaborCost: 6800.0,
      avgEquipmentCost: 2500.0,
    ),
    'Green Gram': CropData(
      emoji: '🟢',
      avgYieldPerAcre: 5.0,
      avgSellingPrice: 10000.0,
      avgSeedCost: 3000.0,
      avgFertilizerCost: 2300.0,
      avgPesticideCost: 1900.0,
      avgIrrigationCost: 1700.0,
      avgLaborCost: 6500.0,
      avgEquipmentCost: 2400.0,
    ),
    'Bengal Gram': CropData(
      emoji: '🟡',
      avgYieldPerAcre: 8.0,
      avgSellingPrice: 6500.0,
      avgSeedCost: 2500.0,
      avgFertilizerCost: 2500.0,
      avgPesticideCost: 2000.0,
      avgIrrigationCost: 1800.0,
      avgLaborCost: 6800.0,
      avgEquipmentCost: 2500.0,
    ),
    'Chickpea & Gram': CropData(
      emoji: '🫘',
      avgYieldPerAcre: 9.0,
      avgSellingPrice: 6000.0,
      avgSeedCost: 2600.0,
      avgFertilizerCost: 2600.0,
      avgPesticideCost: 2100.0,
      avgIrrigationCost: 1900.0,
      avgLaborCost: 7000.0,
      avgEquipmentCost: 2600.0,
    ),
    'Soybean': CropData(
      emoji: '🫘',
      avgYieldPerAcre: 12.0,
      avgSellingPrice: 4500.0,
      avgSeedCost: 2800.0,
      avgFertilizerCost: 2800.0,
      avgPesticideCost: 2300.0,
      avgIrrigationCost: 2100.0,
      avgLaborCost: 7500.0,
      avgEquipmentCost: 2800.0,
    ),
    'Lentil': CropData(
      emoji: '🫘',
      avgYieldPerAcre: 7.0,
      avgSellingPrice: 8500.0,
      avgSeedCost: 3500.0,
      avgFertilizerCost: 2600.0,
      avgPesticideCost: 2200.0,
      avgIrrigationCost: 1900.0,
      avgLaborCost: 7200.0,
      avgEquipmentCost: 2700.0,
    ),

    // PLANTATION CROPS
    'Tea': CropData(
      emoji: '🍵',
      avgYieldPerAcre: 18.0,
      avgSellingPrice: 8000.0,
      avgSeedCost: 15000.0,
      avgFertilizerCost: 5500.0,
      avgPesticideCost: 4500.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 5000.0,
    ),

    // FODDER
    'Napier Hybrid': CropData(
      emoji: '🌱',
      avgYieldPerAcre: 200.0,
      avgSellingPrice: 150.0,
      avgSeedCost: 2000.0,
      avgFertilizerCost: 3000.0,
      avgPesticideCost: 1500.0,
      avgIrrigationCost: 2500.0,
      avgLaborCost: 6000.0,
      avgEquipmentCost: 2500.0,
    ),

    // FLOWERS
    'Chrysanthemum': CropData(
      emoji: '🌸',
      avgYieldPerAcre: 50000.0,
      avgSellingPrice: 5.0,
      avgSeedCost: 8000.0,
      avgFertilizerCost: 5000.0,
      avgPesticideCost: 4000.0,
      avgIrrigationCost: 4500.0,
      avgLaborCost: 12000.0,
      avgEquipmentCost: 4000.0,
    ),
    'Rose': CropData(
      emoji: '🌹',
      avgYieldPerAcre: 60000.0,
      avgSellingPrice: 6.0,
      avgSeedCost: 10000.0,
      avgFertilizerCost: 6000.0,
      avgPesticideCost: 5000.0,
      avgIrrigationCost: 5000.0,
      avgLaborCost: 15000.0,
      avgEquipmentCost: 5000.0,
    ),
    'Marigold': CropData(
      emoji: '🌼',
      avgYieldPerAcre: 45000.0,
      avgSellingPrice: 4.0,
      avgSeedCost: 6000.0,
      avgFertilizerCost: 4500.0,
      avgPesticideCost: 3500.0,
      avgIrrigationCost: 4000.0,
      avgLaborCost: 10000.0,
      avgEquipmentCost: 3500.0,
    ),
  };

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      // Screen title and info
      'Field Profit Estimator',
      'How to Use',
      '1. Select your crop and enter field area\n\n'
          '2. Enter expected yield and selling price\n\n'
          '3. Review pre-filled average costs or customize them\n\n'
          '4. View profit analysis and recommendations\n\n'
          '💡 All costs are per acre. Total costs are calculated automatically.',
      'Got it',

      // Profit summary
      'Net Profit',
      'Net Loss',
      'Revenue',
      'Cost',
      'Margin',

      // Field details section
      '🌾 Field Details',
      'Select Crop',
      'Field Area',
      'acres',
      'Enter area',
      'Season',
      'Kharif',
      'Rabi',
      'Zaid',
      'Year-round',

      // Revenue section
      '💰 Expected Revenue',
      'Expected Yield (per acre)',
      'quintals',
      'Enter expected yield',
      'Average yield for',
      'Selling Price (per quintal)',
      '₹',
      'Enter selling price',
      'Current market price',
      'Total Expected Revenue',

      // Costs section
      '💸 Production Costs (per acre)',
      'Seed Cost',
      'Fertilizer Cost',
      'Pesticide Cost',
      'Irrigation Cost',
      'Labor Cost',
      'Equipment/Machinery Cost',
      'Other Costs',
      'Total Production Cost',
      '/acre',

      // Cost breakdown
      '📊 Cost Breakdown',
      'Seeds',
      'Fertilizer',
      'Pesticides',
      'Irrigation',
      'Labor',
      'Equipment',
      'Others',

      // Insights section
      'Insights & Recommendations',
      '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.',
      '💡 Profit margin is low. Try to optimize input costs.',
      '✅ Excellent profit margin! Your farming is efficient.',
      '📈 Break-even yield:',
      'quintals/acre',
      '💸 Highest cost:',
      '🤖 Consider mechanization to reduce high labor costs.',
      '🌱 High fertilizer cost. Try organic alternatives.',

      // All crop names
      'Apple',
      'Banana',
      'Peach',
      'Pear',
      'Citrus',
      'Lemon',
      'Sweet Orange',
      'Mandarin Orange',
      'Grape',
      'Wine Grapes',
      'Mango',
      'Melon',
      'Watermelon',
      'Papaya',
      'Dragon Fruit',
      'Guava',
      'Strawberry',
      'Currant',
      'Cherry',
      'Apricot',
      'Pineapple',
      'Sapota',
      'Custard Apple',
      'Pomegranate',
      'Brinjal',
      'Cabbage',
      'Carrot',
      'Cauliflower',
      'Cucumber',
      'Zucchini',
      'Tomato',
      'Bitter Gourd',
      'Green Chilli',
      'Capsicum',
      'Onion',
      'Okra',
      'Pumpkin',
      'Sugar Beet',
      'Coffee',
      'Cotton',
      'Tobacco',
      'Sugarcane',
      'Ratoon Sugarcane',
      'Peanut (Groundnut)',
      'Pistachio',
      'Cashew',
      'Olive',
      'Ginger',
      'Turmeric',
      'Cumin',
      'Coriander',
      'Garlic',
      'Dry Chilli',
      'Mustard',
      'Groundnut',
      'Sesame',
      'Castor',
      'Barley',
      'Wheat',
      'Rice',
      'Paddy',
      'Maize',
      'Millet',
      'Bajra',
      'Jowar',
      'Sorghum',
      'Potato',
      'Sweet Potato',
      'Pea',
      'Green Pea',
      'Red Gram',
      'Pigeon Pea',
      'Black Gram',
      'Green Gram',
      'Bengal Gram',
      'Chickpea & Gram',
      'Soybean',
      'Lentil',
      'Tea',
      'Napier Hybrid',
      'Chrysanthemum',
      'Rose',
      'Marigold',
    ]);
    _fieldAreaController.text = '1.0';
    _loadCropDefaults();
  }

  @override
  void dispose() {
    _fieldAreaController.dispose();
    _expectedYieldController.dispose();
    _sellingPriceController.dispose();
    _seedCostController.dispose();
    _fertilizerCostController.dispose();
    _pesticideCostController.dispose();
    _irrigationCostController.dispose();
    _laborCostController.dispose();
    _equipmentCostController.dispose();
    _otherCostController.dispose();
    super.dispose();
  }

  void _loadCropDefaults() {
    final cropData = _cropDatabase[_selectedCrop]!;
    _expectedYieldController.text = cropData.avgYieldPerAcre.toString();
    _sellingPriceController.text = cropData.avgSellingPrice.toString();
    _seedCostController.text = cropData.avgSeedCost.toString();
    _fertilizerCostController.text = cropData.avgFertilizerCost.toString();
    _pesticideCostController.text = cropData.avgPesticideCost.toString();
    _irrigationCostController.text = cropData.avgIrrigationCost.toString();
    _laborCostController.text = cropData.avgLaborCost.toString();
    _equipmentCostController.text = cropData.avgEquipmentCost.toString();
  }

  double get _fieldArea => double.tryParse(_fieldAreaController.text) ?? 1.0;

  // Calculate total revenue
  double get _totalRevenue {
    final yield = double.tryParse(_expectedYieldController.text) ?? 0.0;
    final price = double.tryParse(_sellingPriceController.text) ?? 0.0;
    return yield * price * _fieldArea;
  }

  // Calculate individual costs
  double get _totalSeedCost =>
      (double.tryParse(_seedCostController.text) ?? 0.0) * _fieldArea;
  double get _totalFertilizerCost =>
      (double.tryParse(_fertilizerCostController.text) ?? 0.0) * _fieldArea;
  double get _totalPesticideCost =>
      (double.tryParse(_pesticideCostController.text) ?? 0.0) * _fieldArea;
  double get _totalIrrigationCost =>
      (double.tryParse(_irrigationCostController.text) ?? 0.0) * _fieldArea;
  double get _totalLaborCost =>
      (double.tryParse(_laborCostController.text) ?? 0.0) * _fieldArea;
  double get _totalEquipmentCost =>
      (double.tryParse(_equipmentCostController.text) ?? 0.0) * _fieldArea;
  double get _totalOtherCost =>
      (double.tryParse(_otherCostController.text) ?? 0.0) * _fieldArea;

  // Calculate total cost
  double get _totalCost =>
      _totalSeedCost +
      _totalFertilizerCost +
      _totalPesticideCost +
      _totalIrrigationCost +
      _totalLaborCost +
      _totalEquipmentCost +
      _totalOtherCost;

  // Calculate profit
  double get _netProfit => _totalRevenue - _totalCost;
  double get _profitMargin =>
      _totalRevenue > 0 ? (_netProfit / _totalRevenue) * 100 : 0.0;
  double get _breakEvenYield =>
      _totalCost /
      (double.tryParse(_sellingPriceController.text) ?? 1.0) /
      _fieldArea;

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          tr('Field Profit Estimator'),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.black54),
            onPressed: () => _showInfoDialog(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profit Summary Card (at top)
            _buildProfitSummaryCard(cs),

            const SizedBox(height: 16),

            // Field Details Section
            _buildSectionCard(
              title: tr('🌾 Field Details'),
              cs: cs,
              children: [
                _buildDropdownField(
                  label: tr('Select Crop'),
                  value: _selectedCrop,
                  items: _cropDatabase.keys.toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCrop = value!;
                      _loadCropDefaults();
                    });
                  },
                  prefix: Text(
                    _cropDatabase[_selectedCrop]!.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  label: tr('Field Area'),
                  controller: _fieldAreaController,
                  suffix: tr('acres'),
                  hint: tr('Enter area'),
                ),
                const SizedBox(height: 12),
                _buildDropdownField(
                  label: tr('Season'),
                  value: _selectedSeason,
                  items: const ['Kharif', 'Rabi', 'Zaid', 'Year-round'],
                  onChanged: (value) {
                    setState(() => _selectedSeason = value!);
                  },
                  prefix: const Icon(Icons.calendar_today, size: 20),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Revenue Section
            _buildSectionCard(
              title: tr('💰 Expected Revenue'),
              cs: cs,
              children: [
                _buildTextField(
                  label: tr('Expected Yield (per acre)'),
                  controller: _expectedYieldController,
                  suffix: tr('quintals'),
                  hint: tr('Enter expected yield'),
                  info: '${tr("Average yield for")} ${tr(_selectedCrop)}',
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  label: tr('Selling Price (per quintal)'),
                  controller: _sellingPriceController,
                  suffix: tr('₹'),
                  hint: tr('Enter selling price'),
                  info: tr('Current market price'),
                ),
                const SizedBox(height: 16),
                _buildCalculatedRow(
                  tr('Total Expected Revenue'),
                  _totalRevenue,
                  Colors.green,
                  Icons.trending_up,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Costs Section
            _buildSectionCard(
              title: tr('💸 Production Costs (per acre)'),
              cs: cs,
              children: [
                _buildCostField(
                  label: tr('Seed Cost'),
                  controller: _seedCostController,
                  icon: Icons.grass,
                  color: Colors.green,
                ),
                const SizedBox(height: 12),
                _buildCostField(
                  label: tr('Fertilizer Cost'),
                  controller: _fertilizerCostController,
                  icon: Icons.science,
                  color: Colors.blue,
                ),
                const SizedBox(height: 12),
                _buildCostField(
                  label: tr('Pesticide Cost'),
                  controller: _pesticideCostController,
                  icon: Icons.bug_report,
                  color: Colors.red,
                ),
                const SizedBox(height: 12),
                _buildCostField(
                  label: tr('Irrigation Cost'),
                  controller: _irrigationCostController,
                  icon: Icons.water_drop,
                  color: Colors.cyan,
                ),
                const SizedBox(height: 12),
                _buildCostField(
                  label: tr('Labor Cost'),
                  controller: _laborCostController,
                  icon: Icons.people,
                  color: Colors.orange,
                ),
                const SizedBox(height: 12),
                _buildCostField(
                  label: tr('Equipment/Machinery Cost'),
                  controller: _equipmentCostController,
                  icon: Icons.agriculture,
                  color: Colors.brown,
                ),
                const SizedBox(height: 12),
                _buildCostField(
                  label: tr('Other Costs'),
                  controller: _otherCostController,
                  icon: Icons.more_horiz,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                _buildCalculatedRow(
                  tr('Total Production Cost'),
                  _totalCost,
                  Colors.red,
                  Icons.trending_down,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Cost Breakdown Chart
            _buildCostBreakdownCard(cs),

            const SizedBox(height: 16),

            // Insights & Recommendations
            _buildInsightsCard(cs),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProfitSummaryCard(ColorScheme cs) {
    final isProfit = _netProfit >= 0;
    final profitColor = isProfit ? Colors.green : Colors.red;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isProfit
              ? [Colors.green.shade700, Colors.green.shade500]
              : [Colors.red.shade700, Colors.red.shade500],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: profitColor.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isProfit ? Icons.trending_up : Icons.trending_down,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isProfit ? tr('Net Profit') : tr('Net Loss'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatCurrency(_netProfit.abs()),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildSummaryTile(
                  tr('Revenue'),
                  _formatCurrency(_totalRevenue),
                  Icons.account_balance_wallet,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.3),
              ),
              Expanded(
                child: _buildSummaryTile(
                  tr('Cost'),
                  _formatCurrency(_totalCost),
                  Icons.payments,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.3),
              ),
              Expanded(
                child: _buildSummaryTile(
                  tr('Margin'),
                  '${_profitMargin.toStringAsFixed(1)}%',
                  Icons.percent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTile(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required ColorScheme cs,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String suffix,
    required String hint,
    String? info,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            if (info != null) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: info,
                child: const Icon(
                  Icons.info_outline,
                  size: 16,
                  color: Colors.black38,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            suffixText: suffix,
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.green, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCostField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: label,
              prefixText: '${tr("₹")} ',
              suffixText: tr('/acre'),
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: color, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
    Widget? prefix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              if (prefix != null) ...[prefix, const SizedBox(width: 12)],
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: value,
                    isExpanded: true,
                    items: items
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(tr(item)),
                          ),
                        )
                        .toList(),
                    onChanged: onChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCalculatedRow(
    String label,
    double value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          Text(
            _formatCurrency(value),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostBreakdownCard(ColorScheme cs) {
    final costs = [
      (tr('Seeds'), _totalSeedCost, Colors.green),
      (tr('Fertilizer'), _totalFertilizerCost, Colors.blue),
      (tr('Pesticides'), _totalPesticideCost, Colors.red),
      (tr('Irrigation'), _totalIrrigationCost, Colors.cyan),
      (tr('Labor'), _totalLaborCost, Colors.orange),
      (tr('Equipment'), _totalEquipmentCost, Colors.brown),
      (tr('Others'), _totalOtherCost, Colors.grey),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('📊 Cost Breakdown'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...costs.map((cost) {
            final percentage = _totalCost > 0
                ? (cost.$2 / _totalCost) * 100
                : 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cost.$1,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${_formatCurrency(cost.$2)} (${percentage.toStringAsFixed(1)}%)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cost.$3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: _totalCost > 0 ? cost.$2 / _totalCost : 0,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(cost.$3),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInsightsCard(ColorScheme cs) {
    final insights = <String>[];

    // Generate dynamic insights
    if (_netProfit < 0) {
      insights.add(
        tr(
          '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.',
        ),
      );
    } else if (_profitMargin < 20) {
      insights.add(tr('💡 Profit margin is low. Try to optimize input costs.'));
    } else if (_profitMargin > 40) {
      insights.add(tr('✅ Excellent profit margin! Your farming is efficient.'));
    }

    // Add break-even analysis
    insights.add(
      '${tr("📈 Break-even yield:")} ${_breakEvenYield.toStringAsFixed(1)} ${tr("quintals/acre")}',
    );

    // Highest cost item
    final costMap = {
      tr('Seeds'): _totalSeedCost,
      tr('Fertilizer'): _totalFertilizerCost,
      tr('Pesticides'): _totalPesticideCost,
      tr('Irrigation'): _totalIrrigationCost,
      tr('Labor'): _totalLaborCost,
      tr('Equipment'): _totalEquipmentCost,
    };
    final highestCost = costMap.entries.reduce(
      (a, b) => a.value > b.value ? a : b,
    );
    insights.add(
      '${tr("💸 Highest cost:")} ${highestCost.key} (${_formatCurrency(highestCost.value)})',
    );

    // Recommendations
    if (_totalLaborCost > _totalCost * 0.4) {
      insights.add(tr('🤖 Consider mechanization to reduce high labor costs.'));
    }
    if (_totalFertilizerCost > _totalCost * 0.3) {
      insights.add(tr('🌱 High fertilizer cost. Try organic alternatives.'));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade50, Colors.purple.shade50],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.lightbulb,
                  color: Colors.blue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                tr('Insights & Recommendations'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...insights.map(
            (insight) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(fontSize: 16)),
                  Expanded(
                    child: Text(
                      insight,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.info, color: Colors.blue),
            const SizedBox(width: 8),
            Text(tr('How to Use')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr(
                  '1. Select your crop and enter field area\n\n'
                  '2. Enter expected yield and selling price\n\n'
                  '3. Review pre-filled average costs or customize them\n\n'
                  '4. View profit analysis and recommendations\n\n'
                  '💡 All costs are per acre. Total costs are calculated automatically.',
                ),
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Got it')),
          ),
        ],
      ),
    );
  }
}

class CropData {
  final String emoji;
  final double avgYieldPerAcre;
  final double avgSellingPrice;
  final double avgSeedCost;
  final double avgFertilizerCost;
  final double avgPesticideCost;
  final double avgIrrigationCost;
  final double avgLaborCost;
  final double avgEquipmentCost;

  CropData({
    required this.emoji,
    required this.avgYieldPerAcre,
    required this.avgSellingPrice,
    required this.avgSeedCost,
    required this.avgFertilizerCost,
    required this.avgPesticideCost,
    required this.avgIrrigationCost,
    required this.avgLaborCost,
    required this.avgEquipmentCost,
  });
}
