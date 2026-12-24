import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PickedAddress {
  final String city;
  final String street;
  final double lat;
  final double lng;
  const PickedAddress(this.city, this.street, this.lat, this.lng);
}

/// OpenStreetMap screen: tap the map or use GPS, then confirm.
class LocationPickerScreen extends StatefulWidget {
  final PickedAddress? initial;
  const LocationPickerScreen({super.key, this.initial});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final _map = MapController();
  late LatLng _point;
  bool _chosen = false; // the user must pick a point before confirming
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _chosen = p != null;
    // default view: middle of Pakistan
    _point = p == null ? const LatLng(30.3753, 69.3451) : LatLng(p.lat, p.lng);
  }

  Future<void> _myLocation() async {
    setState(() => _busy = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) showMessage(context, 'Turn on location (GPS)');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) showMessage(context, 'Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _point = LatLng(pos.latitude, pos.longitude);
        _chosen = true;
      });
      _map.move(_point, 16);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not get your location');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // OpenStreetMap address service (works on every device)
  Future<dynamic> _osm(String path, Map<String, String> query) async {
    final uri = Uri.https('nominatim.openstreetmap.org', path,
        {...query, 'format': 'jsonv2', 'accept-language': 'en'});
    final res = await http.get(uri, headers: {
      'User-Agent': 'ShopEase/1.0 (com.example.untitled)'
    }).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return jsonDecode(res.body);
  }

  Future<void> _search(String text) async {
    if (text.trim().isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final list =
          await _osm('/search', {'q': text.trim(), 'countrycodes': 'pk'})
              as List;
      if (!mounted) return;
      if (list.isEmpty) {
        showMessage(context, 'Place not found, try area + city');
        return;
      }
      setState(() {
        _point = LatLng(double.parse(list.first['lat']),
            double.parse(list.first['lon']));
        _chosen = true;
      });
      _map.move(_point, 16);
    } catch (e) {
      if (mounted) showMessage(context, 'Search failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // turn the point into city + street, then go back
  Future<void> _confirm() async {
    setState(() => _busy = true);
    var city = '';
    var street = '';
    try {
      final data = await _osm('/reverse',
          {'lat': '${_point.latitude}', 'lon': '${_point.longitude}'});
      final Map a = data['address'] ?? {};
      city = a['city'] ?? a['town'] ?? a['village'] ?? a['county'] ?? '';
      street = [
        a['house_number'],
        a['road'],
        a['neighbourhood'],
        a['suburb']
      ].whereType<String>().join(', ');
      // no road or area on the map here: use the first parts of the full name
      if (street.isEmpty) {
        street = '${data['display_name'] ?? ''}'.split(', ').take(3).join(', ');
      }
    } catch (e) {
      if (mounted) showMessage(context, 'Address not found: $e');
    }
    if (!mounted) return;
    Navigator.pop(context,
        PickedAddress(city, street, _point.latitude, _point.longitude));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Pick location'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: const InputDecoration(
                hintText: 'Search area, city (press search)',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(child: FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: _point,
          initialZoom: _chosen ? 16 : 5,
          onTap: (_, point) => setState(() {
            _point = point;
            _chosen = true;
          }),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.untitled',
          ),
          if (_chosen)
            MarkerLayer(markers: [
              Marker(
                point: _point,
                width: 44,
                height: 44,
                alignment: Alignment.topCenter,
                child: const Icon(Icons.location_pin,
                    size: 44, color: Colors.red),
              ),
            ]),
          const SimpleAttributionWidget(
              source: Text('OpenStreetMap contributors')),
        ],
      )),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.my_location),
                label: const Text('Use my current location'),
                onPressed: _busy ? null : _myLocation,
              ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'Confirm location',
                loading: _busy,
                onPressed: () {
                  if (_chosen) {
                    _confirm();
                  } else {
                    showMessage(context, 'Tap the map to choose a place');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
