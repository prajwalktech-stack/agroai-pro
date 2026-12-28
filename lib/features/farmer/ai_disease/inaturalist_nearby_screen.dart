// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'inaturalist_map_screen.dart';

import '../../../services/identification/inaturalist_service.dart';
import '../../../services/identification/inaturalist_models.dart';
import '/services/translation/translation_mixin.dart';

class INatNearbyScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String? taxonName;
  const INatNearbyScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    this.taxonName,
  });

  @override
  State<INatNearbyScreen> createState() => _INatNearbyScreenState();
}

class _INatNearbyScreenState extends State<INatNearbyScreen>
    with TranslationMixin {
  final _service = INaturalistService();
  bool _loading = true;
  String? _error;
  List<INatObservation> _items = const [];
  bool _pestsOnly = false;
  int _radiusKm = 25;

  @override
  void initState() {
    super.initState();
    _preloadINatNearbyTranslations();
    _load();
  }

  /// Preload all translations for iNaturalist nearby screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadINatNearbyTranslations() {
    // Screen title
    tr('Nearby Species (iNaturalist)');
    tr('iNaturalist Nearby');
    tr('Species Nearby');
    tr('Local Observations');
    tr('Nearby Nature');
    tr('Around You');

    // Filters
    tr('Pests only');
    tr('Show pests only');
    tr('Filter by pests');
    tr('Pest species');
    tr('Agricultural pests');

    // Radius controls
    tr('Radius');
    tr('Distance');
    tr('Range');
    tr('Search radius');
    tr('Area');
    tr('km');
    tr('kilometers');
    tr('meters');

    // Map actions
    tr('Show on Map');
    tr('Map view');
    tr('View map');
    tr('Open map');
    tr('See map');
    tr('Location map');

    // iNaturalist actions
    tr('View on iNaturalist');
    tr('Open on iNaturalist');
    tr('View online');
    tr('See on website');
    tr('More info');
    tr('Learn more');

    // Quality grades
    tr('Research Grade');
    tr('Needs ID');
    tr('Casual');
    tr('Quality');
    tr('Verified');
    tr('Pending');
    tr('Unverified');

    // Status and errors
    tr('Error');
    tr('Error:');
    tr('Failed to load');
    tr('Loading failed');
    tr('Cannot load data');
    tr('Network error');
    tr('Connection failed');

    // Species info
    tr('Unknown');
    tr('Unknown species');
    tr('Unidentified');
    tr('Not identified');
    tr('Species name');
    tr('Common name');
    tr('Scientific name');
    tr('Taxon');

    // Observation details
    tr('Observed');
    tr('Observed:');
    tr('Observation date');
    tr('Seen on');
    tr('Date');
    tr('Time');
    tr('When');

    // Loading states
    tr('Loading...');
    tr('Loading observations...');
    tr('Fetching data...');
    tr('Please wait');
    tr('Searching...');
    tr('Processing');

    // Empty states
    tr('No observations found');
    tr('No species nearby');
    tr('No data available');
    tr('Nothing found');
    tr('Empty results');
    tr('Try adjusting filters');

    // List actions
    tr('Refresh');
    tr('Reload');
    tr('Pull to refresh');
    tr('Update');
    tr('Retry');

    // Image handling
    tr('Image unavailable');
    tr('No image');
    tr('Photo');
    tr('Thumbnail');
    tr('Picture');

    // Distance indicators
    tr('nearby');
    tr('close');
    tr('within');
    tr('approximately');
    tr('about');
    tr('around');

    // Pest taxa (for reference)
    tr('Hemiptera');
    tr('Lepidoptera');
    tr('Coleoptera');
    tr('Insects');
    tr('Bugs');
    tr('Moths');
    tr('Butterflies');
    tr('Beetles');

    // Additional info
    tr('Observer');
    tr('User');
    tr('Recorder');
    tr('Location');
    tr('Place');
    tr('GPS coordinates');
    tr('Latitude');
    tr('Longitude');

    // Quality indicators
    tr('High quality');
    tr('Good');
    tr('Fair');
    tr('Poor quality');
    tr('Blurry');
    tr('Clear');

    // Actions and buttons
    tr('View details');
    tr('See more');
    tr('Details');
    tr('Info');
    tr('Share');
    tr('Report');
    tr('Flag');

    // Community
    tr('Community');
    tr('Contributors');
    tr('Identifications');
    tr('Comments');
    tr('Activity');

    debugPrint('✅ iNaturalist Nearby Screen: All translations preloaded');
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Example pest-related taxa: Hemiptera(47158), Lepidoptera(47157), Coleoptera(47208)
      final pestTaxa = _pestsOnly ? <int>[47158, 47157, 47208] : null;
      final items = await _service.nearbyObservations(
        latitude: widget.latitude,
        longitude: widget.longitude,
        perPage: 30,
        taxonName: widget.taxonName,
        taxonIds: pestTaxa,
        radiusKm: _radiusKm,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Nearby Species (iNaturalist)'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('${tr('Error:')} $_error'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      FilterChip(
                        label: Text(tr('Pests only')),
                        selected: _pestsOnly,
                        onSelected: (v) {
                          setState(() => _pestsOnly = v);
                          _load();
                        },
                      ),
                      const SizedBox(width: 12),
                      Text(tr('Radius')),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: _radiusKm,
                        items: [5, 10, 25, 50, 100]
                            .map(
                              (e) => DropdownMenuItem(
                                value: e,
                                child: Text('$e ${tr('km')}'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _radiusKm = v);
                          _load();
                        },
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: tr('Map view'),
                        icon: const Icon(Icons.map_outlined),
                        onPressed: () => _showMapDialog(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(8),
                      itemCount: _items.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final ob = _items[i];
                        final tx = ob.taxon;
                        return ListTile(
                          leading: tx?.defaultImageUrl != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    // Some iNat photos may be http; force https to avoid mixed content on web
                                    tx!.defaultImageUrl!.startsWith('http:')
                                        ? tx.defaultImageUrl!.replaceFirst(
                                            'http:',
                                            'https:',
                                          )
                                        : tx.defaultImageUrl!,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stack) =>
                                        Container(
                                          width: 48,
                                          height: 48,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surface,
                                          child: const Icon(
                                            Icons.image_not_supported_outlined,
                                            size: 20,
                                          ),
                                        ),
                                  ),
                                )
                              : const Icon(Icons.biotech_outlined),
                          title: Text(
                            tx?.commonName ?? tx?.name ?? tr('Unknown'),
                          ),
                          subtitle: Text(
                            '${tr('Observed:')}: '
                            '${ob.observedOn != null ? ob.observedOn!.toLocal().toString().split(".").first : "-"} • '
                            '${tx?.name ?? ''}',
                          ),
                          trailing: tx != null
                              ? IconButton(
                                  tooltip: tr('Open on iNaturalist'),
                                  icon: const Icon(Icons.open_in_new),
                                  onPressed: () {
                                    final url = INaturalistService.taxonWebUrl(
                                      tx.id,
                                    );
                                    launchUrl(
                                      Uri.parse(url),
                                      mode: LaunchMode.externalApplication,
                                    );
                                  },
                                )
                              : null,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _showMapDialog(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => INatMapScreen(
          latitude: widget.latitude,
          longitude: widget.longitude,
          observations: _items,
        ),
      ),
    );
  }
}
