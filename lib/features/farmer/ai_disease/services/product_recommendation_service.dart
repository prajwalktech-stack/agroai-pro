import '../models/product_recommendation.dart';

/// Service to provide product recommendations based on disease/health status
class ProductRecommendationService {
  /// Get treatment products for a specific disease
  static List<ProductRecommendation> getTreatmentProducts(String diseaseName) {
    final disease = diseaseName.toLowerCase();

    // Tomato Early Blight
    if (disease.contains('early blight') || disease.contains('early_blight')) {
      return [
        ProductRecommendation(
          id: 'mancozeb_fungicide',
          name: 'Mancozeb 75% WP Fungicide',
          description:
              'Broad-spectrum contact fungicide for early blight control',
          category: 'fungicide',
          price: 299,
          brand: 'Dhanuka',
          imageUrl:
              'https://m.media-amazon.com/images/I/61vR5qZLTsL._SL1500_.jpg',
          dosage: '2g per litre of water',
          rating: 4.3,
          reviewCount: 856,
          benefits: [
            'Controls early blight effectively',
            'Prevents further spread',
            'Safe for edible crops',
            'Long-lasting protection',
          ],
          purchaseLinks: [
            PurchaseLink.amazon('B08XYZ123'),
            PurchaseLink.flipkart('mancozeb-fungicide'),
            PurchaseLink.agrostar('mancozeb 75 wp'),
            PurchaseLink.google('mancozeb fungicide buy online india'),
          ],
        ),
        ProductRecommendation(
          id: 'copper_fungicide',
          name: 'Copper Oxychloride 50% WP',
          description: 'Preventive and curative fungicide for early blight',
          category: 'fungicide',
          price: 249,
          brand: 'Rallis',
          imageUrl:
              'https://m.media-amazon.com/images/I/71Y8qZLMsxL._SL1500_.jpg',
          dosage: '3g per litre of water',
          rating: 4.5,
          reviewCount: 1234,
          benefits: [
            'Copper-based organic solution',
            'Works on multiple diseases',
            'Environmentally friendly',
            'Rain-fast formula',
          ],
          isOrganic: true,
          purchaseLinks: [
            PurchaseLink.amazon('B07ABC456'),
            PurchaseLink.flipkart('copper-oxychloride-fungicide'),
            PurchaseLink.bigbasket('copper fungicide'),
            PurchaseLink.google('copper oxychloride fungicide'),
          ],
        ),
        ProductRecommendation(
          id: 'neem_oil_spray',
          name: 'Organic Neem Oil Spray',
          description: '100% pure neem oil for organic disease control',
          category: 'organic',
          price: 399,
          brand: 'Naturals',
          imageUrl:
              'https://m.media-amazon.com/images/I/61xK8qZLMsL._SL1500_.jpg',
          dosage: '5ml per litre of water',
          rating: 4.6,
          reviewCount: 2341,
          benefits: [
            '100% organic and safe',
            'No chemical residues',
            'Boosts plant immunity',
            'Suitable for kitchen gardens',
          ],
          isOrganic: true,
          purchaseLinks: [
            PurchaseLink.amazon('B09DEF789'),
            PurchaseLink.flipkart('neem-oil-organic'),
            PurchaseLink.bigbasket('organic neem oil'),
            PurchaseLink.google('organic neem oil spray india'),
          ],
        ),
      ];
    }

    // Tomato Late Blight
    if (disease.contains('late blight') || disease.contains('late_blight')) {
      return [
        ProductRecommendation(
          id: 'metalaxyl_fungicide',
          name: 'Metalaxyl 8% + Mancozeb 64% WP',
          description: 'Systemic and contact fungicide for late blight',
          category: 'fungicide',
          price: 549,
          brand: 'Syngenta',
          imageUrl:
              'https://m.media-amazon.com/images/I/71Z9qZLMsL._SL1500_.jpg',
          dosage: '2.5g per litre of water',
          rating: 4.7,
          reviewCount: 967,
          benefits: [
            'Most effective against late blight',
            'Systemic and contact action',
            'Quick results within 2-3 days',
            'Professional grade',
          ],
          purchaseLinks: [
            PurchaseLink.amazon('B08GHI234'),
            PurchaseLink.flipkart('metalaxyl-mancozeb'),
            PurchaseLink.agrostar('metalaxyl mancozeb fungicide'),
            PurchaseLink.google('metalaxyl mancozeb buy'),
          ],
        ),
        ProductRecommendation(
          id: 'bordeaux_mixture',
          name: 'Bordeaux Mixture Fungicide',
          description: 'Traditional copper-based fungicide for late blight',
          category: 'fungicide',
          price: 199,
          brand: 'Coromandel',
          imageUrl:
              'https://m.media-amazon.com/images/I/61Y8qZLMsL._SL1500_.jpg',
          dosage: '5g per litre of water',
          rating: 4.4,
          reviewCount: 1567,
          benefits: [
            'Time-tested solution',
            'Economical option',
            'Organic certified',
            'Prevents multiple diseases',
          ],
          isOrganic: true,
          purchaseLinks: [
            PurchaseLink.amazon('B07JKL567'),
            PurchaseLink.flipkart('bordeaux-mixture'),
            PurchaseLink.bigbasket('bordeaux fungicide'),
            PurchaseLink.google('bordeaux mixture fungicide india'),
          ],
        ),
      ];
    }

    // Tomato Bacterial Spot
    if (disease.contains('bacterial') || disease.contains('bacterial_spot')) {
      return [
        ProductRecommendation(
          id: 'streptocycline_spray',
          name: 'Streptocycline Bactericide',
          description: 'Antibiotic spray for bacterial disease control',
          category: 'pesticide',
          price: 199,
          brand: 'Rallis',
          imageUrl:
              'https://m.media-amazon.com/images/I/61X8qZLMsL._SL1500_.jpg',
          dosage: '1g per 10 litres of water',
          rating: 4.5,
          reviewCount: 734,
          benefits: [
            'Effective against bacteria',
            'Quick action',
            'Low dosage required',
            'Affordable solution',
          ],
          purchaseLinks: [
            PurchaseLink.amazon('B08MNO890'),
            PurchaseLink.flipkart('streptocycline-spray'),
            PurchaseLink.agrostar('streptocycline bactericide'),
            PurchaseLink.google('streptocycline spray for plants'),
          ],
        ),
        ProductRecommendation(
          id: 'copper_hydroxide',
          name: 'Copper Hydroxide 77% WP',
          description: 'Copper-based bactericide and fungicide',
          category: 'fungicide',
          price: 329,
          brand: 'UPL',
          imageUrl:
              'https://m.media-amazon.com/images/I/71Y9qZLMsL._SL1500_.jpg',
          dosage: '2g per litre of water',
          rating: 4.6,
          reviewCount: 892,
          benefits: [
            'Dual action - bacteria and fungi',
            'Preventive and curative',
            'Organic approved',
            'Weather resistant',
          ],
          isOrganic: true,
          purchaseLinks: [
            PurchaseLink.amazon('B09PQR123'),
            PurchaseLink.flipkart('copper-hydroxide'),
            PurchaseLink.google('copper hydroxide bactericide'),
          ],
        ),
      ];
    }

    // Leaf Mold
    if (disease.contains('leaf mold') || disease.contains('leaf_mold')) {
      return [
        ProductRecommendation(
          id: 'chlorothalonil',
          name: 'Chlorothalonil 75% WP Fungicide',
          description: 'Broad-spectrum fungicide for leaf mold',
          category: 'fungicide',
          price: 449,
          brand: 'Dhanuka',
          imageUrl:
              'https://m.media-amazon.com/images/I/61Z8qZLMsL._SL1500_.jpg',
          dosage: '2g per litre of water',
          rating: 4.4,
          reviewCount: 645,
          benefits: [
            'Excellent for greenhouse diseases',
            'Controls leaf mold effectively',
            'Long residual activity',
            'Professional choice',
          ],
          purchaseLinks: [
            PurchaseLink.amazon('B08STU456'),
            PurchaseLink.flipkart('chlorothalonil-fungicide'),
            PurchaseLink.agrostar('chlorothalonil 75 wp'),
            PurchaseLink.google('chlorothalonil fungicide buy'),
          ],
        ),
      ];
    }

    // Spider Mites
    if (disease.contains('spider mite') || disease.contains('spider_mite')) {
      return [
        ProductRecommendation(
          id: 'abamectin_spray',
          name: 'Abamectin 1.9% EC Miticide',
          description: 'Selective miticide for spider mite control',
          category: 'pesticide',
          price: 349,
          brand: 'Syngenta',
          imageUrl:
              'https://m.media-amazon.com/images/I/71X8qZLMsL._SL1500_.jpg',
          dosage: '0.5ml per litre of water',
          rating: 4.7,
          reviewCount: 543,
          benefits: [
            'Highly effective against mites',
            'Long-lasting control',
            'Safe for beneficial insects',
            'Low dosage required',
          ],
          purchaseLinks: [
            PurchaseLink.amazon('B09VWX789'),
            PurchaseLink.flipkart('abamectin-miticide'),
            PurchaseLink.agrostar('abamectin spray'),
            PurchaseLink.google('abamectin spider mite control'),
          ],
        ),
        ProductRecommendation(
          id: 'neem_oil_miticide',
          name: 'Neem Oil Based Miticide',
          description: 'Organic solution for spider mite control',
          category: 'organic',
          price: 299,
          brand: 'Naturals',
          imageUrl:
              'https://m.media-amazon.com/images/I/61Y8qZLMsL._SL1500_.jpg',
          dosage: '5ml per litre of water',
          rating: 4.5,
          reviewCount: 987,
          benefits: [
            '100% organic and safe',
            'No harmful residues',
            'Suitable for edible crops',
            'Eco-friendly option',
          ],
          isOrganic: true,
          purchaseLinks: [
            PurchaseLink.amazon('B09YZA012'),
            PurchaseLink.flipkart('neem-oil-miticide'),
            PurchaseLink.bigbasket('neem oil spray'),
            PurchaseLink.google('organic neem oil for mites'),
          ],
        ),
      ];
    }

    // Default general fungicide for unknown diseases
    return [
      ProductRecommendation(
        id: 'general_fungicide',
        name: 'Multi-Purpose Plant Fungicide',
        description: 'Broad-spectrum fungicide for various plant diseases',
        category: 'fungicide',
        price: 299,
        brand: 'Multiplex',
        imageUrl: 'https://m.media-amazon.com/images/I/71X8qZLMsL._SL1500_.jpg',
        dosage: '2g per litre of water',
        rating: 4.3,
        reviewCount: 1234,
        benefits: [
          'Works on multiple diseases',
          'Safe for most plants',
          'Affordable solution',
          'Easy to use',
        ],
        purchaseLinks: [
          PurchaseLink.amazon('B08BCD234'),
          PurchaseLink.flipkart('multipurpose-fungicide'),
          PurchaseLink.google('plant fungicide buy online'),
        ],
      ),
    ];
  }

  /// Get care recommendations for healthy plants
  static List<PlantCareRecommendation> getHealthyPlantCare(String plantName) {
    final plant = plantName.toLowerCase();

    // Tomato care
    if (plant.contains('tomato')) {
      return [
        PlantCareRecommendation(
          title: 'Regular Fertilization',
          description:
              'Keep your tomato plants thriving with balanced nutrition',
          icon: '🌱',
          tips: [
            'Apply NPK 19:19:19 every 15 days',
            'Use organic compost monthly',
            'Foliar spray with micronutrients',
            'Avoid over-fertilization',
          ],
          recommendedProducts: [
            ProductRecommendation(
              id: 'npk_fertilizer',
              name: 'NPK 19:19:19 Water Soluble Fertilizer',
              description: 'Complete balanced nutrition for tomatoes',
              category: 'fertilizer',
              price: 349,
              brand: 'Multiplex',
              imageUrl:
                  'https://m.media-amazon.com/images/I/71X8qZLMsL._SL1500_.jpg',
              dosage: '5g per litre of water',
              rating: 4.6,
              reviewCount: 3456,
              benefits: [
                'Balanced NPK nutrition',
                'Quick absorption',
                'Promotes flowering and fruiting',
                'Easy to use',
              ],
              purchaseLinks: [
                PurchaseLink.amazon('B08EFG567'),
                PurchaseLink.flipkart('npk-fertilizer'),
                PurchaseLink.bigbasket('npk 19-19-19'),
                PurchaseLink.google('npk 19 19 19 buy online'),
              ],
            ),
            ProductRecommendation(
              id: 'organic_compost',
              name: 'Organic Vermicompost - 5kg',
              description: 'Rich in beneficial microorganisms',
              category: 'fertilizer',
              price: 199,
              brand: 'Naturals',
              imageUrl:
                  'https://m.media-amazon.com/images/I/71Y8qZLMsL._SL1500_.jpg',
              rating: 4.7,
              reviewCount: 5678,
              benefits: [
                '100% organic',
                'Improves soil health',
                'Rich in nutrients',
                'Eco-friendly',
              ],
              isOrganic: true,
              purchaseLinks: [
                PurchaseLink.amazon('B09HIJ890'),
                PurchaseLink.flipkart('vermicompost-organic'),
                PurchaseLink.bigbasket('vermicompost 5kg'),
                PurchaseLink.google('buy vermicompost online'),
              ],
            ),
          ],
        ),
        PlantCareRecommendation(
          title: 'Pest Prevention',
          description: 'Protect your healthy plants from pests',
          icon: '🛡️',
          tips: [
            'Apply neem oil spray weekly',
            'Use yellow sticky traps',
            'Maintain proper plant spacing',
            'Remove weeds regularly',
          ],
          recommendedProducts: [
            ProductRecommendation(
              id: 'neem_oil_preventive',
              name: 'Pure Neem Oil - 500ml',
              description: 'Organic pest repellent and plant tonic',
              category: 'organic',
              price: 299,
              brand: 'Naturals',
              imageUrl:
                  'https://m.media-amazon.com/images/I/61X8qZLMsL._SL1500_.jpg',
              dosage: '5ml per litre of water',
              rating: 4.8,
              reviewCount: 4532,
              benefits: [
                'Prevents pest attacks',
                'Boosts plant immunity',
                '100% organic',
                'Safe for edible crops',
              ],
              isOrganic: true,
              purchaseLinks: [
                PurchaseLink.amazon('B09KLM123'),
                PurchaseLink.flipkart('pure-neem-oil'),
                PurchaseLink.bigbasket('neem oil 500ml'),
                PurchaseLink.google('pure neem oil buy'),
              ],
            ),
          ],
        ),
        PlantCareRecommendation(
          title: 'Watering & Care',
          description: 'Maintain optimal growing conditions',
          icon: '💧',
          tips: [
            'Water deeply but less frequently',
            'Water at the base, not leaves',
            'Mulch to retain moisture',
            'Avoid waterlogging',
          ],
        ),
        PlantCareRecommendation(
          title: 'Pruning & Support',
          description: 'Help your plants grow strong and productive',
          icon: '✂️',
          tips: [
            'Remove lower leaves for air circulation',
            'Stake plants for support',
            'Pinch off suckers regularly',
            'Prune damaged leaves promptly',
          ],
        ),
      ];
    }

    // Generic plant care
    return [
      PlantCareRecommendation(
        title: 'Regular Fertilization',
        description: 'Keep your plants healthy with proper nutrition',
        icon: '🌱',
        tips: [
          'Apply balanced fertilizer monthly',
          'Use organic compost regularly',
          'Monitor plant growth',
          'Adjust based on plant needs',
        ],
        recommendedProducts: [
          ProductRecommendation(
            id: 'all_purpose_fertilizer',
            name: 'All-Purpose Plant Food',
            description: 'Complete nutrition for all plants',
            category: 'fertilizer',
            price: 249,
            brand: 'Multiplex',
            rating: 4.5,
            reviewCount: 2345,
            benefits: [
              'Suitable for all plants',
              'Easy application',
              'Balanced nutrients',
              'Affordable',
            ],
            purchaseLinks: [
              PurchaseLink.amazon('B08NOP456'),
              PurchaseLink.flipkart('all-purpose-fertilizer'),
              PurchaseLink.google('all purpose plant food'),
            ],
          ),
        ],
      ),
    ];
  }

  /// Get fertilizer recommendations for healthy plants
  static List<ProductRecommendation> getFertilizerRecommendations(
    String plantName,
  ) {
    return [
      ProductRecommendation(
        id: 'npk_balanced',
        name: 'NPK 19:19:19 - 1kg',
        description: 'Balanced nutrition for all growth stages',
        category: 'fertilizer',
        price: 349,
        brand: 'Multiplex',
        imageUrl: 'https://m.media-amazon.com/images/I/71X8qZLMsL._SL1500_.jpg',
        dosage: '5g per litre of water',
        rating: 4.6,
        reviewCount: 3456,
        benefits: [
          'Complete balanced nutrition',
          'Promotes healthy growth',
          'Increases yield',
          'Water soluble',
        ],
        purchaseLinks: [
          PurchaseLink.amazon('B08QRS789'),
          PurchaseLink.flipkart('npk-fertilizer-1kg'),
          PurchaseLink.agrostar('npk 19-19-19'),
          PurchaseLink.google('npk fertilizer buy online'),
        ],
      ),
      ProductRecommendation(
        id: 'seaweed_extract',
        name: 'Seaweed Extract Plant Booster',
        description: 'Organic growth enhancer with micronutrients',
        category: 'organic',
        price: 449,
        brand: 'Naturals',
        imageUrl: 'https://m.media-amazon.com/images/I/61Y8qZLMsL._SL1500_.jpg',
        dosage: '2ml per litre of water',
        rating: 4.7,
        reviewCount: 1234,
        benefits: [
          '100% organic',
          'Boosts plant immunity',
          'Enhances root growth',
          'Stress relief',
        ],
        isOrganic: true,
        purchaseLinks: [
          PurchaseLink.amazon('B09TUV012'),
          PurchaseLink.flipkart('seaweed-extract'),
          PurchaseLink.bigbasket('seaweed plant booster'),
          PurchaseLink.google('seaweed extract organic'),
        ],
      ),
    ];
  }
}
