import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/location_provider.dart';
import '../../utils/app_localizations.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const bool _mapsEnabled =
      bool.fromEnvironment('GOOGLE_MAPS_ENABLED', defaultValue: false);
  final _locationController = TextEditingController();
  final _pinController = TextEditingController();
  GoogleMapController? _mapController;
  LatLng? _selectedPosition;
  Placemark? _selectedPlacemark;
  String? _selectedAddress;
  bool _isSearching = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _locationController.dispose();
    _pinController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  LatLng _initialPosition(LocationProvider provider) {
    if (provider.latitude != null && provider.longitude != null) {
      return LatLng(provider.latitude!, provider.longitude!);
    }
    return const LatLng(22.5937, 78.9629);
  }

  Future<void> _searchLocation() async {
    final pin = _pinController.text.trim();
    final query =
        pin.isNotEmpty ? '$pin, India' : _locationController.text.trim();
    if (query.isEmpty) {
      _showMessage('Enter a location or PIN code to search.');
      return;
    }
    if (pin.isNotEmpty && !RegExp(r'^\d{4,10}$').hasMatch(pin)) {
      _showMessage('Enter a valid PIN code.');
      return;
    }

    setState(() => _isSearching = true);
    try {
      final results = await locationFromAddress(query);
      if (results.isEmpty) {
        throw StateError('No matching location was found.');
      }

      final result = results.first;
      final position = LatLng(result.latitude, result.longitude);
      await _selectPosition(position);
      await _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: position, zoom: 15),
        ),
      );
    } catch (error) {
      _showMessage('Could not find that location: $error');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _selectPosition(LatLng position) async {
    setState(() {
      _selectedPosition = position;
      _selectedPlacemark = null;
      _selectedAddress =
          '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
    });

    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (!mounted || placemarks.isEmpty) return;

      final placemark = placemarks.first;
      final parts = [
        placemark.name,
        placemark.subLocality,
        placemark.locality,
        placemark.administrativeArea,
        placemark.postalCode,
      ]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toSet()
          .toList();
      setState(() {
        _selectedPlacemark = placemark;
        if (parts.isNotEmpty) _selectedAddress = parts.join(', ');
      });
    } catch (error) {
      _showMessage(
        'Address lookup failed ($error). You can still save the coordinates.',
      );
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isSaving = true);
    try {
      await context.read<LocationProvider>().useCurrentLocation();
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _showMessage('Could not get current location: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openInGoogleMaps() async {
    final provider = context.read<LocationProvider>();
    final position = _selectedPosition ??
        (provider.latitude != null && provider.longitude != null
            ? LatLng(provider.latitude!, provider.longitude!)
            : null);
    final query = position == null
        ? _locationController.text.trim()
        : '${position.latitude},${position.longitude}';
    if (query.isEmpty) {
      _showMessage('Select or search for a place first.');
      return;
    }

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': query},
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showMessage('Could not open Google Maps.');
    }
  }

  Future<void> _saveSelectedLocation() async {
    final locationProvider = context.read<LocationProvider>();
    final position = _selectedPosition ??
        (locationProvider.latitude != null && locationProvider.longitude != null
            ? LatLng(locationProvider.latitude!, locationProvider.longitude!)
            : null);
    if (position == null) {
      _showMessage('Tap the map or search for a place first.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final placemark = _selectedPlacemark;
      final name = [
        placemark?.subLocality,
        placemark?.locality,
        placemark?.administrativeArea,
        placemark?.name,
      ].whereType<String>().map((value) => value.trim()).firstWhere(
            (value) => value.isNotEmpty,
            orElse: () =>
                '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}',
          );
      final pin = _pinController.text.trim().isNotEmpty
          ? _pinController.text.trim()
          : placemark?.postalCode;

      await locationProvider.setLocation(
        locationName: name,
        address: _selectedAddress,
        lat: position.latitude,
        lng: position.longitude,
        pincode: pin,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _showMessage('Could not save location: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = context.watch<LocationProvider>();
    final initialPosition = _initialPosition(locationProvider);
    final displayedPosition = _selectedPosition ??
        (locationProvider.latitude != null && locationProvider.longitude != null
            ? LatLng(locationProvider.latitude!, locationProvider.longitude!)
            : null);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Select Location'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _locationController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchLocation(),
                  decoration: InputDecoration(
                    hintText: context.tr('Search location or address'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pinController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchLocation(),
                        decoration: InputDecoration(
                          hintText: context.tr('Search by PIN Code'),
                          prefixIcon: const Icon(Icons.pin_drop_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _isSearching ? null : _searchLocation,
                      child: _isSearching
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(context.tr('Search')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _useCurrentLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(context.tr('Use Current Location')),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: _openInGoogleMaps,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Open in Google Maps'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                if (_mapsEnabled) GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: initialPosition,
                    zoom: locationProvider.latitude == null ? 4.5 : 14,
                  ),
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: _selectPosition,
                  markers: {
                    if (displayedPosition != null)
                      Marker(
                        markerId: const MarkerId('selected-location'),
                        position: displayedPosition,
                      ),
                  },
                ),
                if (!_mapsEnabled)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _selectedAddress ??
                            'Search for a place or use your current location. '
                            'Map view requires a configured Google Maps key.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                if (_mapsEnabled) Positioned(
                  right: 12,
                  top: 12,
                  child: FloatingActionButton.small(
                    heroTag: 'current-location-map-button',
                    tooltip: context.tr('Use Current Location'),
                    onPressed: _isSaving ? null : _useCurrentLocation,
                    child: const Icon(Icons.my_location),
                  ),
                ),
                if (_mapsEnabled) Positioned(
                  left: 12,
                  top: 12,
                  child: Card(
                    color: Theme.of(context).colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(context.tr('Tap map to select a location')),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _selectedAddress ??
                        (locationProvider.address.isNotEmpty
                            ? locationProvider.address
                            : context.tr('No location selected')),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveSelectedLocation,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(context.tr('Use This Location')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
