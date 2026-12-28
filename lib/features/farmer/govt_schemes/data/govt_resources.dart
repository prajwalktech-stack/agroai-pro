// Centralized curated government resources and portals for the Govt Schemes UI.

class GovtResourceItem {
  final String id; // usually the URL
  final String title;
  final String description;
  final String url;
  final List<String> tags;
  final String? actionLabel;
  const GovtResourceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    this.tags = const [],
    this.actionLabel,
  });
}

class GovtResourcesProvider {
  const GovtResourcesProvider();

  // Schemes (central)
  List<GovtResourceItem> schemes() => const [
    GovtResourceItem(
      id: 'https://pmkisan.gov.in',
      title: 'PM-KISAN (Income Support for Farmers)',
      description:
          'Central scheme providing income support to eligible farmer families.',
      url: 'https://pmkisan.gov.in',
      tags: ['central', 'income'],
    ),
    GovtResourceItem(
      id: 'https://pmfby.gov.in',
      title: 'PM Fasal Bima Yojana (Crop Insurance)',
      description:
          'Insurance coverage and financial support to farmers in the event of crop failure.',
      url: 'https://pmfby.gov.in',
      tags: ['central', 'insurance'],
    ),
    GovtResourceItem(
      id: 'https://pmksy.gov.in',
      title: 'PMKSY (Per Drop More Crop)',
      description:
          'Micro-irrigation support for drip and sprinkler to improve water use efficiency.',
      url: 'https://pmksy.gov.in',
      tags: ['central', 'irrigation'],
    ),
    GovtResourceItem(
      id: 'https://soilhealth.dac.gov.in',
      title: 'Soil Health Card',
      description:
          'Soil testing and nutrient recommendations for improved productivity.',
      url: 'https://soilhealth.dac.gov.in',
      tags: ['central', 'soil'],
    ),
    GovtResourceItem(
      id: 'https://enam.gov.in',
      title: 'e-NAM (National Agriculture Market)',
      description:
          'PAN-India electronic trading portal to network APMC mandis.',
      url: 'https://enam.gov.in',
      tags: ['central', 'market'],
    ),
    GovtResourceItem(
      id: 'https://mkisan.gov.in',
      title: 'mKisan (Advisories & Services)',
      description: 'SMS/IVR/agri advisory services and helplines for farmers.',
      url: 'https://mkisan.gov.in',
      tags: ['central', 'advisory'],
    ),
    GovtResourceItem(
      id: 'https://www.nabard.org',
      title: 'NABARD (Credit & Subsidy Schemes)',
      description:
          'Refinance, KCC information, and development schemes through banks.',
      url: 'https://www.nabard.org',
      tags: ['central', 'credit'],
    ),
    GovtResourceItem(
      id: 'https://nhb.gov.in',
      title: 'National Horticulture Board',
      description:
          'Schemes for horticulture, cold chain and post-harvest infrastructure.',
      url: 'https://nhb.gov.in',
      tags: ['central', 'horticulture'],
    ),
  ];

  // Facilities
  List<GovtResourceItem> facilities() => const [
    GovtResourceItem(
      id: 'https://icar.org.in',
      title: 'Krishi Vigyan Kendras (KVKs)',
      description:
          'Frontline extension centers by ICAR for training, demonstrations, and advisories.',
      url: 'https://icar.org.in',
      tags: ['facility', 'training'],
      actionLabel: 'Visit ICAR',
    ),
    GovtResourceItem(
      id: 'https://agrimachinery.nic.in',
      title: 'Agri Machinery & Custom Hiring (CHCs)',
      description:
          'Information on farm machinery, testing institutes, and renting services (CHC).',
      url: 'https://agrimachinery.nic.in',
      tags: ['facility', 'machinery'],
    ),
    GovtResourceItem(
      id: 'https://soilhealth.dac.gov.in',
      title: 'Soil Testing Labs & Fertilizer Advisory',
      description:
          'Locate soil testing labs and get nutrient recommendations (Soil Health Card).',
      url: 'https://soilhealth.dac.gov.in',
      tags: ['facility', 'soil'],
    ),
    GovtResourceItem(
      id: 'https://wdra.gov.in',
      title: 'Warehousing & Cold Storage (WDRA)',
      description:
          'Accredited warehouses, negotiable warehouse receipts and norms.',
      url: 'https://wdra.gov.in',
      tags: ['facility', 'postharvest'],
    ),
  ];

  // Machinery
  List<GovtResourceItem> machinery() => const [
    GovtResourceItem(
      id: 'https://mnre.gov.in',
      title: 'Solar Pumps (PM-KUSUM)',
      description:
          'Solar-powered irrigation pumps and stand-alone systems for reducing diesel costs.',
      url: 'https://mnre.gov.in',
      tags: ['irrigation', 'power'],
    ),
    GovtResourceItem(
      id: 'https://pmksy.gov.in',
      title: 'Drip & Sprinkler Kits (Micro-irrigation)',
      description:
          'Water-efficient irrigation systems supported under PMKSY – Per Drop More Crop.',
      url: 'https://pmksy.gov.in',
      tags: ['irrigation'],
    ),
    GovtResourceItem(
      id: 'https://agrimachinery.nic.in',
      title: 'Tractors, Power Tillers & Implements',
      description:
          'Purchase assistance and CHC rentals; certified models and testing institutes.',
      url: 'https://agrimachinery.nic.in',
      tags: ['power'],
    ),
    GovtResourceItem(
      id: 'https://nhb.gov.in',
      title: 'Post-harvest: Graders, Dryers, Cold Chain',
      description:
          'Infrastructure for minimizing losses and improving quality for better market prices.',
      url: 'https://nhb.gov.in',
      tags: ['postharvest'],
    ),
  ];

  // Technologies
  List<GovtResourceItem> technologies() => const [
    GovtResourceItem(
      id: 'https://digitalsky.dgca.gov.in',
      title: 'Drones in Agriculture (DGCA/UPI/Grants)',
      description:
          'Use cases: spraying, mapping, crop health monitoring; check registration & policies.',
      url: 'https://digitalsky.dgca.gov.in',
      tags: ['drones'],
    ),
    GovtResourceItem(
      id: 'https://icar.org.in',
      title: 'Precision Farming & Sensors',
      description:
          'Soil moisture sensors, IoT devices, and decision support for optimized inputs.',
      url: 'https://icar.org.in',
      tags: ['sensors'],
    ),
    GovtResourceItem(
      id: 'https://bhuvan.nrsc.gov.in',
      title: 'Remote Sensing & Satellite Data',
      description:
          'Access maps and crop monitoring tools for planning and risk mitigation.',
      url: 'https://bhuvan.nrsc.gov.in',
      tags: ['remote-sensing'],
    ),
    GovtResourceItem(
      id: 'https://mausam.imd.gov.in',
      title: 'Agromet & Weather Services',
      description:
          'District-level forecasts and agromet advisories to plan irrigation and operations.',
      url: 'https://mausam.imd.gov.in',
      tags: ['weather'],
    ),
    GovtResourceItem(
      id: 'https://nhb.gov.in',
      title: 'Protected Cultivation & Hydroponics',
      description:
          'Greenhouses, shade-net houses and soilless cultivation best practices and support.',
      url: 'https://nhb.gov.in',
      tags: ['protected'],
    ),
  ];

  // Central links
  List<GovtResourceItem> centralLinks() => const [
    GovtResourceItem(
      id: 'https://agricoop.gov.in',
      title: 'Ministry of Agriculture & Farmers Welfare',
      description: 'Policies, schemes and official updates for agriculture.',
      url: 'https://agricoop.gov.in',
      tags: ['central'],
    ),
    GovtResourceItem(
      id: 'https://agmarknet.gov.in',
      title: 'Agmarknet (Market Prices)',
      description: 'Daily mandi prices and arrivals information.',
      url: 'https://agmarknet.gov.in',
      tags: ['central', 'market'],
    ),
    GovtResourceItem(
      id: 'https://enam.gov.in',
      title: 'e-NAM (National Agriculture Market)',
      description: 'Trade online and view prices across integrated mandis.',
      url: 'https://enam.gov.in',
      tags: ['central', 'market'],
    ),
    GovtResourceItem(
      id: 'https://pmkisan.gov.in',
      title: 'PM-KISAN',
      description: 'Beneficiary status, registration and FAQs.',
      url: 'https://pmkisan.gov.in',
      tags: ['central', 'income'],
    ),
    GovtResourceItem(
      id: 'https://pmfby.gov.in',
      title: 'PM Fasal Bima Yojana',
      description: 'Crop insurance portal for farmers and stakeholders.',
      url: 'https://pmfby.gov.in',
      tags: ['central', 'insurance'],
    ),
  ];

  // Quick search helpers
  List<GovtResourceItem> quickSearches() => const [
    GovtResourceItem(
      id: 'https://www.google.com/search?q=ICAR+KVK+directory+near+me',
      title: 'Nearest Krishi Vigyan Kendra',
      description: 'Find your nearest KVK and training center.',
      url: 'https://www.google.com/search?q=ICAR+KVK+directory+near+me',
      actionLabel: 'Search',
      tags: ['search'],
    ),
    GovtResourceItem(
      id: 'https://www.google.com/search?q=state+agriculture+schemes+official+site',
      title: 'State Agriculture Schemes',
      description: 'Find state-specific subsidy and grant programs.',
      url:
          'https://www.google.com/search?q=state+agriculture+schemes+official+site',
      actionLabel: 'Search',
      tags: ['search'],
    ),
  ];

  // Popular state portals; where unsure, prefer adding more via quick-search in UI.
  Map<String, List<GovtResourceItem>> statePortals() => {
    'Maharashtra': const [
      GovtResourceItem(
        id: 'https://krishi.maharashtra.gov.in',
        title: 'Maharashtra Agriculture Department',
        description: 'Official state agriculture department portal.',
        url: 'https://krishi.maharashtra.gov.in',
        tags: ['state', 'maharashtra'],
      ),
    ],
    'Karnataka': const [
      GovtResourceItem(
        id: 'https://raitamitra.karnataka.gov.in',
        title: 'Karnataka – Raita Mitra',
        description: 'Farmer services and schemes information.',
        url: 'https://raitamitra.karnataka.gov.in',
        tags: ['state', 'karnataka'],
      ),
    ],
    'Tamil Nadu': const [
      GovtResourceItem(
        id: 'https://www.tnagri.tn.gov.in',
        title: 'Tamil Nadu Agriculture Department',
        description: 'Official state agriculture department portal.',
        url: 'https://www.tnagri.tn.gov.in',
        tags: ['state', 'tamilnadu'],
      ),
    ],
    'Telangana': const [
      GovtResourceItem(
        id: 'https://agri.telangana.gov.in',
        title: 'Telangana Agriculture Department',
        description: 'Official agriculture department portal.',
        url: 'https://agri.telangana.gov.in',
        tags: ['state', 'telangana'],
      ),
    ],
    'Rajasthan': const [
      GovtResourceItem(
        id: 'https://agriculture.rajasthan.gov.in',
        title: 'Rajasthan Agriculture Department',
        description: 'Official agriculture department portal.',
        url: 'https://agriculture.rajasthan.gov.in',
        tags: ['state', 'rajasthan'],
      ),
    ],
    'Haryana': const [
      GovtResourceItem(
        id: 'https://agriharyana.gov.in',
        title: 'Haryana Agriculture Department',
        description: 'Official agriculture department portal.',
        url: 'https://agriharyana.gov.in',
        tags: ['state', 'haryana'],
      ),
    ],
    'Uttar Pradesh': const [
      GovtResourceItem(
        id: 'https://upagripardarshi.gov.in',
        title: 'UP Agriculture (Pardarshi)',
        description: 'State agriculture information and services.',
        url: 'https://upagripardarshi.gov.in',
        tags: ['state', 'uttarpradesh'],
      ),
    ],
    'Madhya Pradesh': const [
      GovtResourceItem(
        id: 'https://mpkrishi.mp.gov.in',
        title: 'MP Agriculture Department',
        description: 'Official agriculture department portal.',
        url: 'https://mpkrishi.mp.gov.in',
        tags: ['state', 'madhyapradesh'],
      ),
    ],
    'Kerala': const [
      GovtResourceItem(
        id: 'https://www.keralaagriculture.gov.in',
        title: 'Kerala Agriculture Department',
        description: 'Official agriculture department portal.',
        url: 'https://www.keralaagriculture.gov.in',
        tags: ['state', 'kerala'],
      ),
    ],
    'Odisha': const [
      GovtResourceItem(
        id: 'https://agri.odisha.gov.in',
        title: 'Odisha Agriculture & Farmers Empowerment',
        description: 'Official agriculture department portal.',
        url: 'https://agri.odisha.gov.in',
        tags: ['state', 'odisha'],
      ),
    ],
    'Punjab': const [
      GovtResourceItem(
        id: 'https://agripunjab.gov.in',
        title: 'Punjab Agriculture Department',
        description: 'Official agriculture department portal.',
        url: 'https://agripunjab.gov.in',
        tags: ['state', 'punjab'],
      ),
    ],
    'West Bengal': const [
      GovtResourceItem(
        id: 'https://matirkatha.net',
        title: 'Matir Katha (West Bengal Agriculture)',
        description: 'Agriculture information portal.',
        url: 'https://matirkatha.net',
        tags: ['state', 'westbengal'],
      ),
    ],
    'Andhra Pradesh': const [
      GovtResourceItem(
        id: 'https://apagrisnet.gov.in',
        title: 'AP Agri Dept (AP Agrisnet)',
        description: 'State agriculture information and services.',
        url: 'https://apagrisnet.gov.in',
        tags: ['state', 'andhrapradesh'],
      ),
    ],
    'Gujarat': const [
      GovtResourceItem(
        id: 'https://dag.gujarat.gov.in',
        title: 'Directorate of Agriculture, Gujarat',
        description: 'Official agriculture department portal.',
        url: 'https://dag.gujarat.gov.in',
        tags: ['state', 'gujarat'],
      ),
    ],
  };

  // Simple filter helper
  List<GovtResourceItem> filter(
    List<GovtResourceItem> src, {
    String query = '',
    Set<String> tags = const {},
  }) {
    final q = query.trim().toLowerCase();
    return src
        .where((e) {
          final matchesQuery =
              q.isEmpty ||
              e.title.toLowerCase().contains(q) ||
              e.description.toLowerCase().contains(q);
          final matchesTags = tags.isEmpty || e.tags.any(tags.contains);
          return matchesQuery && matchesTags;
        })
        .toList(growable: false);
  }
}
