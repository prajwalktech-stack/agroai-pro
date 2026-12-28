import 'dart:math' as math;
import 'dart:typed_data';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Simple WMS TileProvider for Google Maps Flutter using EPSG:3857 WebMercator.
class WmsTileProvider extends TileProvider {
  final String baseUrl; // e.g. https://maps.isric.org/mapserv?map=/map/soc.map
  final String layers; // e.g. soc_0-30cm_mean
  final String format; // e.g. image/png
  final bool transparent;
  final Map<String, String>? extraParams; // e.g. { 'styles': '' }

  WmsTileProvider({
    required this.baseUrl,
    required this.layers,
    this.format = 'image/png',
    this.transparent = true,
    this.extraParams,
  });

  static const int _tileSize = 256;
  static const double _originShift = 2 * math.pi * 6378137 / 2.0; // meters

  @override
  Future<Tile> getTile(int x, int y, int? zoom) async {
    final z = zoom ?? 0;
    final n = math.pow(2.0, z).toDouble();
    final res = 2 * _originShift / (_tileSize * n);

    final minx = x * _tileSize * res - _originShift;
    final maxx = (x + 1) * _tileSize * res - _originShift;
    final maxy = _originShift - y * _tileSize * res;
    final miny = _originShift - (y + 1) * _tileSize * res;

    final params = <String, String>{
      'service': 'WMS',
      'request': 'GetMap',
      'version': '1.1.1',
      'layers': layers,
      'styles': '',
      'format': format,
      'transparent': transparent ? 'true' : 'false',
      'height': '256',
      'width': '256',
      'srs': 'EPSG:3857',
      'bbox': '$minx,$miny,$maxx,$maxy',
    };
    if (extraParams != null) params.addAll(extraParams!);

    final uri = Uri.parse(baseUrl).replace(
      queryParameters: {...Uri.parse(baseUrl).queryParameters, ...params},
    );

    final resp = await http.get(uri);
    if (resp.statusCode == 200) {
      final bytes = Uint8List.fromList(resp.bodyBytes);
      return Tile(_tileSize, _tileSize, bytes);
    }
    // On error, return an empty transparent tile to avoid breaking the map.
    return Tile(_tileSize, _tileSize, Uint8List(0));
  }
}
