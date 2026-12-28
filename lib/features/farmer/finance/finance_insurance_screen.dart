// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/translation/translation_mixin.dart';

/// Finance & Insurance — AgroAI Pro
/// - Configure API keys for government-style services (secured outside code via --dart-define).
/// - EMI calculator and insurance quotes.
/// - Schemes eligibility and claims overview.
class FinanceInsuranceScreen extends StatefulWidget {
  const FinanceInsuranceScreen({super.key});
  @override
  State<FinanceInsuranceScreen> createState() => _FinanceInsuranceScreenState();
}

class _FinanceInsuranceScreenState extends State<FinanceInsuranceScreen>
    with TranslationMixin {
  // Preference keys
  static const _kPrefUpdatesState = 'pref_updates_state';

  // Controllers
  final _emiPrincipalCtrl = TextEditingController(text: '100000');
  final _emiRateCtrl = TextEditingController(text: '10'); // % annual
  final _emiTenureCtrl = TextEditingController(text: '12'); // months

  // Eligibility inputs
  String _state = 'Maharashtra';
  String _crop = 'Tomato';
  final _areaCtrl = TextEditingController(
    text: '2.0',
  ); // acres/hectares (unit-agnostic)

  @override
  void initState() {
    super.initState();
    _preloadFinanceInsuranceTranslations();
    _loadPrefs();
  }

  void _preloadFinanceInsuranceTranslations() {
    preloadTranslations([
      // Screen title & banner
      'Finance & Insurance',
      'Smart Finance',
      'Connect government-style services securely, calculate EMIs, check eligibility, and manage insurance.',

      // Insurance schemes section
      'Government Agricultural Insurance Schemes',
      'Official schemes by Government of India with subsidized premiums for farmers',

      // Insurance plan titles & descriptions
      'PMFBY - Pradhan Mantri Fasal Bima Yojana',
      'Comprehensive crop insurance with premium: 2% (Kharif), 1.5% (Rabi), 5% (Horticulture)',
      'Premium varies by crop & sum insured',
      'Weather Based Crop Insurance (WBCIS)',
      'Parametric insurance for rainfall, temperature, humidity deviations affecting crops',
      'Government subsidized premium',
      'Livestock Insurance Scheme',
      'Coverage for cattle, buffalo, sheep, goat, pig & poultry against death due to diseases',
      'Subsidy up to 50% for small farmers',
      'Kisan Credit Card (KCC) Insurance',
      'Personal accident insurance (₹50,000) & asset insurance for KCC holders',
      'Included with KCC benefits',
      'Coconut Palm Insurance Scheme (CPIS)',
      'Insurance for coconut palms against natural calamities & pest attacks',
      '50% premium subsidy by govt',
      'Unified Package Insurance Scheme (UPIS)',
      'Life, asset & crop insurance package for farmers with financial assistance',
      'Comprehensive farmer protection',

      // Insurance actions
      'Official Portal',
      'Download PDF',
      'PDF not available for',
      'Opening PDF brochure for',
      'Unable to open PDF. Please try again later.',
      'Error opening PDF:',

      // EMI Calculator
      'EMI Calculator',
      'Loan amount (₹)',
      'Interest rate (% p.a.)',
      'Tenure (months)',
      'Calculate',
      'EMI:',
      'Total:',

      // Schemes eligibility
      'Schemes Eligibility',
      'State',
      'Crop',
      'Area (e.g., acres)',
      'Check Eligibility',
      'Eligible for multiple schemes (subject to verification).',
      'Not eligible based on provided details.',

      // Crop names
      'Tomato',
      'Rice',
      'Wheat',
      'Cotton',

      // Finance updates
      'Finance Updates & Benefits',
      'New Interest Subvention for KCC Loans',
      'Govt announces subvention on short-term crop loans under Kisan Credit Card.',
      'PMFBY Enrollment Window Open',
      'Farmers can enroll for Kharif season insurance under PMFBY until the deadline.',
      'Subsidy Update: Farm Machinery',
      'State-level subsidies updated for tractors and implements; check eligibility.',

      // State resources
      'State Resources —',
      'No links available for',
      'yet.',
      'Dept. of Agriculture, Maharashtra',
      'APMC (Maharashtra) - Markets',
      'Dept. of Agriculture, Karnataka',
      'APMC (Karnataka) - Markets',
      'Dept. of Agriculture, Gujarat',
      'Gujarat State Agricultural Marketing Board',
      'Dept. of Agriculture, Punjab',
      'Punjab Mandi Board',

      // Government resources
      'Government Resources',
      'Ministry of Agriculture & Farmers Welfare',
      'PM-KISAN',
      'PMFBY Crop Insurance',
      'Agri Machinery Portal',

      // State schemes browser
      'State Schemes & Benefits',
      'Bookmarked:',
      'Search schemes',
      'No schemes match your filters.',
      'Remove bookmark',
      'Bookmark',
      'Open Portal',

      // Scheme categories
      'Insurance',
      'Subsidy',
      'Credit',
      'Market',
      'Training',

      // Scheme details
      'PMFBY Crop Insurance',
      'Pradhan Mantri Fasal Bima Yojana enrollment and claim support for Kharif/Rabi.',
      'Farm Machinery Subsidy',
      'Subsidy on tractors and implements under state agriculture machinery schemes.',
      'Kisan Credit Card (KCC) Facilitation',
      'Short-term credit for crop production with interest subvention.',
      'APMC Market Information',
      'Access mandi information and marketing support from state portals.',
      'Farmer Training Programs',
      'Capacity building programs for farmers on modern agriculture practices.',
      'Micro-Irrigation Subsidy',
      'State subsidy for drip/sprinkler irrigation systems to improve water use efficiency.',

      // Indian states (all 28 states)
      'Andhra Pradesh',
      'Arunachal Pradesh',
      'Assam',
      'Bihar',
      'Chhattisgarh',
      'Goa',
      'Gujarat',
      'Haryana',
      'Himachal Pradesh',
      'Jharkhand',
      'Karnataka',
      'Kerala',
      'Madhya Pradesh',
      'Maharashtra',
      'Manipur',
      'Meghalaya',
      'Mizoram',
      'Nagaland',
      'Odisha',
      'Punjab',
      'Rajasthan',
      'Sikkim',
      'Tamil Nadu',
      'Telangana',
      'Tripura',
      'Uttar Pradesh',
      'Uttarakhand',
      'West Bengal',

      // Additional insurance details
      'From ₹',
      '/season',
      'Verified Official Scheme',
      'Learn More',
      'Apply Now',

      // EMI results
      'Monthly EMI',
      'Total Interest',
      'Total Payment',
      'Principal Amount',
      'Interest Rate',
      'Loan Tenure',
      'months',
      'years',

      // Eligibility messages
      'Checking eligibility...',
      'Please enter valid details',
      'Area must be greater than 0',
      'Select state and crop',
      'Based on your inputs:',
      'You may be eligible for:',
      'schemes',
      'Please verify with authorities',

      // Bookmark actions
      'Added to bookmarks',
      'Removed from bookmarks',
      'View bookmarked schemes',
      'No bookmarks yet',

      // Filter & search
      'Filter by category',
      'All categories',
      'Clear filters',
      'Search results',
      'Found',
      'scheme(s)',
      'matching your search',

      // Links & actions
      'Visit website',
      'View details',
      'External link',
      'Opening in browser...',
      'Link copied',
      'Share scheme',

      // Error messages
      'Failed to load schemes',
      'Network error',
      'Please try again',
      'No internet connection',
      'Service unavailable',

      // Success messages
      'Successfully loaded',
      'Data updated',
      'Preferences saved',

      // Additional scheme info
      'Enrollment deadline',
      'Application process',
      'Required documents',
      'Contact information',
      'Helpline number',
      'Email support',

      // Premium & coverage
      'Premium amount',
      'Sum insured',
      'Coverage period',
      'Claim process',
      'Policy details',
      'Terms & conditions',

      // Credit & loans
      'Interest rate',
      'Loan amount',
      'Repayment period',
      'Processing fee',
      'Collateral required',
      'Eligibility criteria',

      // Subsidy info
      'Subsidy percentage',
      'Maximum subsidy',
      'Benefit amount',
      'Application deadline',
      'Disbursement timeline',

      // Market info
      'Market prices',
      'Commodity rates',
      'Trading information',
      'Mandi details',
      'Price trends',

      // Training programs
      'Course duration',
      'Training schedule',
      'Registration open',
      'Certification',
      'Free training',
      'Subsidized training',

      // Additional UI elements
      'Loading...',
      'Refresh',
      'Updated',
      'ago',
      'Today',
      'Yesterday',
      'Last updated',
      'More info',
      'Less info',
      'Expand',
      'Collapse',
      'Show more',
      'Show less',

      // Navigation
      'Back',
      'Next',
      'Previous',
      'Continue',
      'Cancel',
      'Close',
      'Done',
      'Save',

      // Status indicators
      'Active',
      'Inactive',
      'Pending',
      'Approved',
      'Rejected',
      'Processing',
      'Completed',

      // Additional features
      'Compare schemes',
      'Recommended for you',
      'Popular schemes',
      'New schemes',
      'Recently viewed',
      'Trending',

      // Help & support
      'Need help?',
      'Contact support',
      'FAQs',
      'User guide',
      'Tutorial',
      'Feedback',
      'Report issue',
    ]);
    debugPrint('✅ Finance & Insurance Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _emiPrincipalCtrl.dispose();
    _emiRateCtrl.dispose();
    _emiTenureCtrl.dispose();
    _areaCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Restore selected state for updates/resources if present
      _state = prefs.getString(_kPrefUpdatesState) ?? _state;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Finance & Insurance'))),
      backgroundColor: theme.colorScheme.surface,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _GradientBanner(
              title: tr('Smart Finance'),
              subtitle: tr(
                'Connect government-style services securely, calculate EMIs, check eligibility, and manage insurance.',
              ),
            ),
            const SizedBox(height: 12),
            // New: State-wise schemes & benefits browser (search + filters + bookmarks)
            const _StateSchemesBrowser(),
            const SizedBox(height: 16),
            const _InsurancePlansSection(),
            const SizedBox(height: 16),
            _EmiCalculatorCard(
              principalCtrl: _emiPrincipalCtrl,
              rateCtrl: _emiRateCtrl,
              tenureMonthsCtrl: _emiTenureCtrl,
            ),
            const SizedBox(height: 16),
            const _FinanceUpdatesSection(),
            const SizedBox(height: 16),
            _SchemesEligibilityCard(
              state: _state,
              crop: _crop,
              areaCtrl: _areaCtrl,
              onStateChanged: (v) async {
                setState(() => _state = v);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString(_kPrefUpdatesState, _state);
              },
              onCropChanged: (v) => setState(() => _crop = v),
            ),
            const SizedBox(height: 16),
            _StateResourcesSection(state: _state),
            const SizedBox(height: 16),
            const _GovtResourcesSection(),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Insurance plans
// ————————————————————————————————————————————————
class _InsurancePlansSection extends StatefulWidget {
  const _InsurancePlansSection();
  @override
  State<_InsurancePlansSection> createState() => _InsurancePlansSectionState();
}

class _InsurancePlansSectionState extends State<_InsurancePlansSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plans = const <_PlanCardData>[
      _PlanCardData(
        title: 'PMFBY - Pradhan Mantri Fasal Bima Yojana',
        subtitle:
            'Comprehensive crop insurance with premium: 2% (Kharif), 1.5% (Rabi), 5% (Horticulture)',
        premiumFrom: 0,
        premiumText: 'Premium varies by crop & sum insured',
        link: 'https://pmfby.gov.in/',
        pdfUrl: 'https://pmfby.gov.in/pdf/PMFBY_Operational_Guidelines.pdf',
        officialScheme: true,
      ),
      _PlanCardData(
        title: 'Weather Based Crop Insurance (WBCIS)',
        subtitle:
            'Parametric insurance for rainfall, temperature, humidity deviations affecting crops',
        premiumFrom: 0,
        premiumText: 'Government subsidized premium',
        link: 'https://agricoop.gov.in/',
        pdfUrl:
            'https://agricoop.nic.in/sites/default/files/WBCIS_Guidelines.pdf',
        officialScheme: true,
      ),
      _PlanCardData(
        title: 'Livestock Insurance Scheme',
        subtitle:
            'Coverage for cattle, buffalo, sheep, goat, pig & poultry against death due to diseases',
        premiumFrom: 0,
        premiumText: 'Subsidy up to 50% for small farmers',
        link: 'https://dahd.nic.in/',
        pdfUrl:
            'https://dahd.nic.in/sites/default/filess/Livestock%20Insurance%20Scheme.pdf',
        officialScheme: true,
      ),
      _PlanCardData(
        title: 'Kisan Credit Card (KCC) Insurance',
        subtitle:
            'Personal accident insurance (₹50,000) & asset insurance for KCC holders',
        premiumFrom: 0,
        premiumText: 'Included with KCC benefits',
        link: 'https://agricoop.gov.in/en',
        pdfUrl:
            'https://agricoop.nic.in/sites/default/files/KCC_Scheme_Details.pdf',
        officialScheme: true,
      ),
      _PlanCardData(
        title: 'Coconut Palm Insurance Scheme (CPIS)',
        subtitle:
            'Insurance for coconut palms against natural calamities & pest attacks',
        premiumFrom: 0,
        premiumText: '50% premium subsidy by govt',
        link: 'https://www.coconutboard.gov.in/',
        pdfUrl: 'https://coconutboard.gov.in/Documents/CPIS-guidelines.pdf',
        officialScheme: true,
      ),
      _PlanCardData(
        title: 'Unified Package Insurance Scheme (UPIS)',
        subtitle:
            'Life, asset & crop insurance package for farmers with financial assistance',
        premiumFrom: 0,
        premiumText: 'Comprehensive farmer protection',
        link: 'https://agricoop.nic.in/',
        pdfUrl:
            'https://agricoop.nic.in/sites/default/files/UPIS_Scheme_Document.pdf',
        officialScheme: true,
      ),
    ];

    Future<void> openLink(String url) async {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.security,
                    size: 16,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tr('Government Agricultural Insurance Schemes'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: .3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(
                      Icons.verified_user,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        'Official schemes by Government of India with subsidized premiums for farmers',
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final two = c.maxWidth >= 900;
                final cards = plans
                    .map((p) => _PlanCard(data: p, onOpenLink: openLink))
                    .toList();
                if (two) {
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: cards
                        .map(
                          (w) =>
                              SizedBox(width: (c.maxWidth - 12) / 2, child: w),
                        )
                        .toList(),
                  );
                }
                return Column(
                  children: [
                    for (final w in cards) ...[w, const SizedBox(height: 12)],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCardData {
  const _PlanCardData({
    required this.title,
    required this.subtitle,
    required this.premiumFrom,
    this.premiumText,
    this.link,
    this.pdfUrl,
    this.officialScheme = false,
  });
  final String title, subtitle;
  final int premiumFrom;
  final String? premiumText;
  final String? link;
  final String? pdfUrl;
  final bool officialScheme;
}

class _PlanCard extends StatefulWidget {
  const _PlanCard({required this.data, this.onOpenLink});
  final _PlanCardData data;
  final void Function(String)? onOpenLink;
  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final onOpenLink = widget.onOpenLink;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: data.officialScheme
              ? theme.colorScheme.primary.withValues(alpha: .3)
              : theme.colorScheme.outlineVariant.withValues(alpha: .5),
          width: data.officialScheme ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  tr(data.title),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (data.officialScheme) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.verified,
                    size: 16,
                    color: Colors.blue,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(tr(data.subtitle), style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          if (data.premiumText != null)
            _Badge(
              tr(data.premiumText!),
              color: theme.colorScheme.surfaceContainerHighest,
            )
          else
            _Badge(
              'From ₹${data.premiumFrom}/season',
              color: theme.colorScheme.surfaceContainerHighest,
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (data.link != null && onOpenLink != null) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (widget.onOpenLink != null &&
                          widget.data.link != null) {
                        widget.onOpenLink!(widget.data.link!);
                      }
                    },
                    icon: const Icon(
                      Icons.language,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      tr('Official Portal'),
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _downloadPDF(context, data),
                  icon: const Icon(
                    Icons.picture_as_pdf,
                    size: 16,
                    color: Colors.white,
                  ),
                  label: Text(
                    tr('Download PDF'),
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    elevation: 2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmiCalculatorCard extends StatefulWidget {
  const _EmiCalculatorCard({
    required this.principalCtrl,
    required this.rateCtrl,
    required this.tenureMonthsCtrl,
  });
  final TextEditingController principalCtrl, rateCtrl, tenureMonthsCtrl;
  @override
  State<_EmiCalculatorCard> createState() => _EmiCalculatorCardState();
}

class _EmiCalculatorCardState extends State<_EmiCalculatorCard>
    with TranslationMixin {
  double? _emi;
  double? _total;

  @override
  void initState() {
    super.initState();
    preloadTranslations(['Calculate']);
  }

  void _calc() {
    final p = double.tryParse(widget.principalCtrl.text.replaceAll(',', ''));
    final rAnnual = double.tryParse(widget.rateCtrl.text);
    final n = int.tryParse(widget.tenureMonthsCtrl.text);
    if (p == null ||
        rAnnual == null ||
        n == null ||
        p <= 0 ||
        rAnnual <= 0 ||
        n <= 0) {
      setState(() {
        _emi = null;
        _total = null;
      });
      return;
    }
    final r = rAnnual / 12 / 100;
    final pow = (1 + r);
    final num = p * r * _pow(pow, n);
    final den = _pow(pow, n) - 1;
    final emi = den == 0 ? 0.0 : num / den;
    setState(() {
      _emi = emi;
      _total = emi * n.toDouble();
    });
  }

  double _pow(double a, int b) {
    var res = 1.0;
    for (var i = 0; i < b; i++) {
      res *= a;
    }
    return res;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.calculate,
                    size: 16,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  tr('EMI Calculator'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final two = c.maxWidth >= 900;
                final fields = <Widget>[
                  TextField(
                    controller: widget.principalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tr('Loan amount (₹)'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  TextField(
                    controller: widget.rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tr('Interest rate (% p.a.)'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  TextField(
                    controller: widget.tenureMonthsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tr('Tenure (months)'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ];
                if (two) {
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: fields
                        .map(
                          (w) =>
                              SizedBox(width: (c.maxWidth - 12) / 2, child: w),
                        )
                        .toList(),
                  );
                }
                return Column(
                  children: [
                    for (final w in fields) ...[w, const SizedBox(height: 12)],
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _calc,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(tr('Calculate')),
                ),
                const SizedBox(width: 12),
                if (_emi != null)
                  _Badge(
                    'EMI: ₹${_emi!.toStringAsFixed(0)}',
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
                if (_total != null) ...[
                  const SizedBox(width: 6),
                  _Badge(
                    'Total: ₹${_total!.toStringAsFixed(0)}',
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Schemes Eligibility
// ————————————————————————————————————————————————

class _SchemesEligibilityCard extends StatefulWidget {
  const _SchemesEligibilityCard({
    required this.state,
    required this.crop,
    required this.areaCtrl,
    required this.onStateChanged,
    required this.onCropChanged,
  });
  final String state;
  final String crop;
  final TextEditingController areaCtrl;
  final ValueChanged<String> onStateChanged;
  final ValueChanged<String> onCropChanged;
  @override
  State<_SchemesEligibilityCard> createState() =>
      _SchemesEligibilityCardState();
}

class _SchemesEligibilityCardState extends State<_SchemesEligibilityCard>
    with TranslationMixin {
  String? _result;

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Tomato',
      'Rice',
      'Wheat',
      'Cotton',
      'Check Eligibility',
    ]);
  }

  void _check() {
    final area = double.tryParse(widget.areaCtrl.text) ?? 0;
    // Simple mock logic: area >= 1 and crop in set qualifies for some schemes
    final supportedCrops = {'Tomato', 'Rice', 'Wheat', 'Cotton'};
    final eligible = area >= 1 && supportedCrops.contains(widget.crop);
    setState(() {
      _result = eligible
          ? tr('Eligible for multiple schemes (subject to verification).')
          : tr('Not eligible based on provided details.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.fact_check,
                    size: 16,
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  tr('Schemes Eligibility'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final two = c.maxWidth >= 900;
                final fields = <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: widget.state,
                    items: _kIndianStates
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) =>
                        v != null ? widget.onStateChanged(v) : null,
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: 'State',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: widget.crop,
                    items: [
                      DropdownMenuItem(
                        value: 'Tomato',
                        child: Text(tr('Tomato')),
                      ),
                      DropdownMenuItem(value: 'Rice', child: Text(tr('Rice'))),
                      DropdownMenuItem(
                        value: 'Wheat',
                        child: Text(tr('Wheat')),
                      ),
                      DropdownMenuItem(
                        value: 'Cotton',
                        child: Text(tr('Cotton')),
                      ),
                    ],
                    onChanged: (v) =>
                        v != null ? widget.onCropChanged(v) : null,
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: tr('Crop'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  TextField(
                    controller: widget.areaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tr('Area (e.g., acres)'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ];
                if (two) {
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: fields
                        .map(
                          (w) =>
                              SizedBox(width: (c.maxWidth - 12) / 2, child: w),
                        )
                        .toList(),
                  );
                }
                return Column(
                  children: [
                    for (final w in fields) ...[w, const SizedBox(height: 12)],
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _check,
                  icon: const Icon(Icons.search_outlined),
                  label: Text(tr('Check Eligibility')),
                ),
                const SizedBox(width: 12),
                if (_result != null)
                  _Badge(
                    _result!,
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// (Agmarknet live prices card removed as part of API pivot.)
// ————————————————————————————————————————————————
// Finance Updates (curated)
// ————————————————————————————————————————————————

class _FinanceUpdatesSection extends StatefulWidget {
  const _FinanceUpdatesSection();
  @override
  State<_FinanceUpdatesSection> createState() => _FinanceUpdatesSectionState();
}

class _FinanceUpdatesSectionState extends State<_FinanceUpdatesSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final updates = [
      (
        tr('New Interest Subvention for KCC Loans'),
        tr(
          'Govt announces subvention on short-term crop loans under Kisan Credit Card.',
        ),
        'https://agricoop.gov.in/en',
      ),
      (
        tr('PMFBY Enrollment Window Open'),
        tr(
          'Farmers can enroll for Kharif season insurance under PMFBY until the deadline.',
        ),
        'https://pmfby.gov.in/',
      ),
      (
        tr('Subsidy Update: Farm Machinery'),
        tr(
          'State-level subsidies updated for tractors and implements; check eligibility.',
        ),
        'https://agrimachinery.nic.in/',
      ),
    ];
    Future<void> open(String url) async {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.newspaper,
                    size: 16,
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  tr('Finance Updates & Benefits'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (title, desc, url) in updates)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.campaign,
                    color: Colors.amber,
                    size: 20,
                  ),
                ),
                title: Text(title),
                subtitle: Text(desc),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                onTap: () => open(url),
              ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// State Resources (selected state)
// ————————————————————————————————————————————————

class _StateResourcesSection extends StatefulWidget {
  const _StateResourcesSection({required this.state});
  final String state;
  @override
  State<_StateResourcesSection> createState() => _StateResourcesSectionState();
}

class _StateResourcesSectionState extends State<_StateResourcesSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final theme = Theme.of(context);
    Map<String, List<(String, String)>> linksByState = {
      'Maharashtra': [
        (
          'Dept. of Agriculture, Maharashtra',
          'https://maharashtra.gov.in/1146/Departments',
        ),
        ('APMC (Maharashtra) - Markets', 'https://msamb.com/'),
      ],
      'Karnataka': [
        (
          'Dept. of Agriculture, Karnataka',
          'https://raitamitra.karnataka.gov.in/',
        ),
        (
          'APMC (Karnataka) - Markets',
          'https://www.krishimaratavahini.kar.nic.in/',
        ),
      ],
      'Gujarat': [
        ('Dept. of Agriculture, Gujarat', 'https://agri.gujarat.gov.in/'),
        (
          'Gujarat State Agricultural Marketing Board',
          'https://gsamb.gujarat.gov.in/',
        ),
      ],
      'Punjab': [
        ('Dept. of Agriculture, Punjab', 'https://agri.punjab.gov.in/'),
        ('Punjab Mandi Board', 'https://mandiboard.nic.in/'),
      ],
    };
    final items = linksByState[state] ?? [];
    Future<void> open(String url) async {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.location_on,
                    size: 16,
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${tr('State Resources —')} $state',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Text(
                '${tr('No links available for')} $state ${tr('yet.')}',
                style: theme.textTheme.bodySmall,
              ),
            for (final (title, url) in items)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.link,
                    color: Colors.deepPurple,
                    size: 20,
                  ),
                ),
                title: Text(title),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                onTap: () => open(url),
              ),
          ],
        ),
      ),
    );
  }
}
// Shared bits
// ————————————————————————————————————————————————

class _GradientBanner extends StatelessWidget {
  const _GradientBanner({required this.title, required this.subtitle});
  final String title, subtitle;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            Colors.blue.shade700.withValues(alpha: .15),
            Colors.blue.shade400.withValues(alpha: .15),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.blue.shade300.withValues(alpha: .5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.shade700.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.account_balance_wallet,
              color: Colors.blue.shade700,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.color});
  final String text;
  final Color? color;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}

// Centralized list of Indian States (only)
const List<String> _kIndianStates = [
  'Andhra Pradesh',
  'Arunachal Pradesh',
  'Assam',
  'Bihar',
  'Chhattisgarh',
  'Goa',
  'Gujarat',
  'Haryana',
  'Himachal Pradesh',
  'Jharkhand',
  'Karnataka',
  'Kerala',
  'Madhya Pradesh',
  'Maharashtra',
  'Manipur',
  'Meghalaya',
  'Mizoram',
  'Nagaland',
  'Odisha',
  'Punjab',
  'Rajasthan',
  'Sikkim',
  'Tamil Nadu',
  'Telangana',
  'Tripura',
  'Uttar Pradesh',
  'Uttarakhand',
  'West Bengal',
];

enum _SchemeCategory { insurance, subsidy, credit, market, training }

extension _SchemeCategoryX on _SchemeCategory {
  String get label => switch (this) {
    _SchemeCategory.insurance => 'Insurance',
    _SchemeCategory.subsidy => 'Subsidy',
    _SchemeCategory.credit => 'Credit',
    _SchemeCategory.market => 'Market',
    _SchemeCategory.training => 'Training',
  };
  String get key => name;
  static _SchemeCategory? fromKey(String key) {
    for (final v in _SchemeCategory.values) {
      if (v.key == key) return v;
    }
    return null;
  }
}

class _Scheme {
  const _Scheme({
    required this.id,
    required this.state,
    required this.title,
    required this.description,
    required this.category,
    this.link,
  });
  final String id;
  final String state;
  final String title;
  final String description;
  final _SchemeCategory category;
  final String? link;
}

class _SchemesRepository {
  // In-app curated data for demonstration; extend with more states/schemes.
  final List<_Scheme> _data = const [
    _Scheme(
      id: 'MH-PMFBY',
      state: 'Maharashtra',
      title: 'PMFBY Crop Insurance',
      description:
          'Pradhan Mantri Fasal Bima Yojana enrollment and claim support for Kharif/Rabi.',
      category: _SchemeCategory.insurance,
      link: 'https://pmfby.gov.in/',
    ),
    _Scheme(
      id: 'MH-MACH-SUB',
      state: 'Maharashtra',
      title: 'Farm Machinery Subsidy',
      description:
          'Subsidy on tractors and implements under state agriculture machinery schemes.',
      category: _SchemeCategory.subsidy,
      link: 'https://agrimachinery.nic.in/',
    ),
    _Scheme(
      id: 'KA-KCC',
      state: 'Karnataka',
      title: 'Kisan Credit Card (KCC) Facilitation',
      description:
          'Short-term credit for crop production with interest subvention.',
      category: _SchemeCategory.credit,
      link: 'https://agricoop.gov.in/en',
    ),
    _Scheme(
      id: 'KA-MARKET-LINK',
      state: 'Karnataka',
      title: 'APMC Market Information',
      description:
          'Access mandi information and marketing support from state portals.',
      category: _SchemeCategory.market,
      link: 'https://www.krishimaratavahini.kar.nic.in/',
    ),
    _Scheme(
      id: 'GJ-TRAIN',
      state: 'Gujarat',
      title: 'Farmer Training Programs',
      description:
          'Capacity building programs for farmers on modern agriculture practices.',
      category: _SchemeCategory.training,
    ),
    _Scheme(
      id: 'PB-PMFBY',
      state: 'Punjab',
      title: 'PMFBY Crop Insurance',
      description:
          'Central crop insurance scheme enrollment support for Punjab farmers.',
      category: _SchemeCategory.insurance,
      link: 'https://pmfby.gov.in/',
    ),
    _Scheme(
      id: 'PB-SUBSIDY-IRR',
      state: 'Punjab',
      title: 'Micro-Irrigation Subsidy',
      description:
          'State subsidy for drip/sprinkler irrigation systems to improve water use efficiency.',
      category: _SchemeCategory.subsidy,
    ),
  ];

  List<_Scheme> all() => _data;
}

// ——————————————————————————————————————————————
// State Schemes & Benefits browser (search + filters + bookmarks)
// ——————————————————————————————————————————————

class _StateSchemesBrowser extends StatefulWidget {
  const _StateSchemesBrowser();
  @override
  State<_StateSchemesBrowser> createState() => _StateSchemesBrowserState();
}

class _StateSchemesBrowserState extends State<_StateSchemesBrowser>
    with TranslationMixin {
  static const _kPrefSchemesState = 'pref_schemes_state';
  static const _kPrefSchemesQuery = 'pref_schemes_query';
  static const _kPrefSchemesCategories = 'pref_schemes_categories';
  static const _kPrefSchemesBookmarks = 'pref_schemes_bookmarks';

  final _repo = _SchemesRepository();
  final _queryCtrl = TextEditingController();
  String _state = 'Maharashtra';
  final Set<_SchemeCategory> _selectedCats = {..._SchemeCategory.values};
  final Set<String> _bookmarks = {};

  @override
  void initState() {
    super.initState();
    preloadTranslations(['Open Portal']);
    _loadPrefs();
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _state = prefs.getString(_kPrefSchemesState) ?? _state;
      _queryCtrl.text = prefs.getString(_kPrefSchemesQuery) ?? '';
      final cats = prefs.getStringList(_kPrefSchemesCategories);
      if (cats != null && cats.isNotEmpty) {
        _selectedCats
          ..clear()
          ..addAll(
            cats.map(_SchemeCategoryX.fromKey).whereType<_SchemeCategory>(),
          );
      }
      final bm = prefs.getStringList(_kPrefSchemesBookmarks) ?? const [];
      _bookmarks
        ..clear()
        ..addAll(bm);
    });
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPrefSchemesState, _state);
    await prefs.setString(_kPrefSchemesQuery, _queryCtrl.text);
    await prefs.setStringList(
      _kPrefSchemesCategories,
      _selectedCats.map((e) => e.key).toList(),
    );
    await prefs.setStringList(_kPrefSchemesBookmarks, _bookmarks.toList());
  }

  void _toggleCat(_SchemeCategory c) async {
    setState(() {
      if (_selectedCats.contains(c)) {
        _selectedCats.remove(c);
      } else {
        _selectedCats.add(c);
      }
    });
    await _persist();
  }

  void _toggleBookmark(String id) async {
    setState(() {
      if (_bookmarks.contains(id)) {
        _bookmarks.remove(id);
      } else {
        _bookmarks.add(id);
      }
    });
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = _repo.all();
    final q = _queryCtrl.text.trim().toLowerCase();
    final filtered = all.where((s) {
      if (s.state != _state) return false;
      if (!_selectedCats.contains(s.category)) return false;
      if (q.isEmpty) return true;
      return s.title.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q);
    }).toList();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.assured_workload,
                    size: 16,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  tr('State Schemes & Benefits'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (_bookmarks.isNotEmpty)
                  _Badge(
                    '${tr('Bookmarked:')} ${_bookmarks.length}',
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, c) {
                final two = c.maxWidth >= 900;
                final widgets = <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: _state,
                    items: _kIndianStates
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) async {
                      if (v == null) return;
                      setState(() => _state = v);
                      await _persist();
                    },
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: 'State',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  TextField(
                    controller: _queryCtrl,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: tr('Search schemes'),
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _persist(),
                  ),
                ];
                if (two) {
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: widgets
                        .map(
                          (w) =>
                              SizedBox(width: (c.maxWidth - 12) / 2, child: w),
                        )
                        .toList(),
                  );
                }
                return Column(
                  children: [
                    for (final w in widgets) ...[w, const SizedBox(height: 12)],
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _SchemeCategory.values.map((c) {
                final selected = _selectedCats.contains(c);
                return FilterChip(
                  label: Text(c.label),
                  selected: selected,
                  onSelected: (_) => _toggleCat(c),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            if (filtered.isEmpty)
              Text(
                tr('No schemes match your filters.'),
                style: theme.textTheme.bodySmall,
              )
            else ...[
              const SizedBox(height: 4),
              for (final s in filtered)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: .5,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            _Badge(
                              s.category.label,
                              color: theme.colorScheme.surfaceContainerHighest,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.description,
                              style: theme.textTheme.bodySmall,
                            ),
                            if (s.link != null) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () async {
                                    final uri = Uri.parse(s.link!);
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  },
                                  icon: Icon(
                                    Icons.language,
                                    size: 16,
                                    color: Colors.blue.shade700,
                                  ),
                                  label: Text(tr('Open Portal')),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: _bookmarks.contains(s.id)
                            ? tr('Remove bookmark')
                            : tr('Bookmark'),
                        onPressed: () => _toggleBookmark(s.id),
                        icon: Icon(
                          _bookmarks.contains(s.id)
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

// ——————————————————————————————————————————————
// Govt Resources (static links)
// ——————————————————————————————————————————————

class _GovtResourcesSection extends StatefulWidget {
  const _GovtResourcesSection();
  @override
  State<_GovtResourcesSection> createState() => _GovtResourcesSectionState();
}

class _GovtResourcesSectionState extends State<_GovtResourcesSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final links = const [
      (
        'Ministry of Agriculture & Farmers Welfare',
        'https://agricoop.gov.in/en',
      ),
      ('PM-KISAN', 'https://pmkisan.gov.in/'),
      ('PMFBY Crop Insurance', 'https://pmfby.gov.in/'),
      ('Agri Machinery Portal', 'https://agrimachinery.nic.in/'),
    ];
    Future<void> open(String url) async {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.cyan.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.public, size: 16, color: Colors.cyan),
                ),
                const SizedBox(width: 6),
                Text(
                  tr('Government Resources'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (title, url) in links)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.lightGreen.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.account_balance,
                    color: Colors.lightGreen,
                    size: 20,
                  ),
                ),
                title: Text(title),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                onTap: () => open(url),
              ),
          ],
        ),
      ),
    );
  }
}

// ——————————————————————————————————————————————
// Helpers
// ——————————————————————————————————————————————

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> _downloadPDF(BuildContext context, _PlanCardData plan) async {
  if (plan.pdfUrl == null || plan.pdfUrl!.isEmpty) {
    _showSnack(
      context,
      '${_tr(context, 'PDF not available for')} ${plan.title}',
    );
    return;
  }

  try {
    // Show loading message
    _showSnack(
      context,
      '${_tr(context, 'Opening PDF brochure for')} ${plan.title}...',
    );

    // Launch the PDF URL in external browser/viewer
    final uri = Uri.parse(plan.pdfUrl!);
    final canLaunch = await canLaunchUrl(uri);

    if (canLaunch) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        _showSnack(
          context,
          _tr(context, 'Unable to open PDF. Please try again later.'),
        );
      }
    }
  } catch (e) {
    if (context.mounted) {
      _showSnack(
        context,
        '${_tr(context, 'Error opening PDF:')} ${e.toString()}',
      );
    }
  }
}

// Helper function to get translation from context
String _tr(BuildContext context, String text) {
  final state = context.findAncestorStateOfType<State>();
  if (state is _FinanceInsuranceScreenState) {
    return state.tr(text);
  }
  return text;
}
