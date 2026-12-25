import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationProvider extends ChangeNotifier {
  String _currentLocation = 'Select Location';
  String _address = '';
  double? _latitude;
  double? _longitude;
  String? _pincode;

  String get currentLocation => _currentLocation;
  String get address => _address;
  double? get latitude => _latitude;
  double? get longitude => _longitude;
  String? get pincode => _pincode;

  LocationProvider() {
    _loadLocation();
  }

  Future<void> _loadLocation() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLocation = prefs.getString('currentLocation') ?? 'Select Location';
    _address = prefs.getString('address') ?? '';
    _latitude = prefs.getDouble('latitude');
    _longitude = prefs.getDouble('longitude');
    _pincode = prefs.getString('pincode');
    notifyListeners();
  }

  Future<void> setLocation({
    required String locationName,
    String? address,
    double? lat,
    double? lng,
    String? pincode,
  }) async {
    _currentLocation = locationName;
    _address = address ?? '';
    _latitude = lat;
    _longitude = lng;
    _pincode = pincode;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currentLocation', locationName);
    if (address == null || address.isEmpty) {
      await prefs.remove('address');
    } else {
      await prefs.setString('address', address);
    }
    if (lat == null) {
      await prefs.remove('latitude');
    } else {
      await prefs.setDouble('latitude', lat);
    }
    if (lng == null) {
      await prefs.remove('longitude');
    } else {
      await prefs.setDouble('longitude', lng);
    }
    if (pincode == null || pincode.isEmpty) {
      await prefs.remove('pincode');
    } else {
      await prefs.setString('pincode', pincode);
    }
    notifyListeners();
  }

  Future<void> useCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Enable location services and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError('Enable location permission in Android settings.');
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 20),
    );
    List<Placemark> placemarks;
    try {
      placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
    } on Exception catch (error) {
      debugPrint('Reverse geocoding failed: $error');
      placemarks = [];
    }
    final placemark = placemarks.isEmpty ? null : placemarks.first;
    final name = [
      placemark?.subLocality,
      placemark?.locality,
      placemark?.administrativeArea,
    ].whereType<String>().map((value) => value.trim()).firstWhere(
          (value) => value.isNotEmpty,
          orElse: () =>
              '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}',
        );
    final address = [
      placemark?.name,
      placemark?.subLocality,
      placemark?.locality,
      placemark?.administrativeArea,
      placemark?.postalCode,
    ].whereType<String>().map((value) => value.trim()).where((v) => v.isNotEmpty)
        .toSet().join(', ');
    await setLocation(
      locationName: name,
      address: address,
      lat: position.latitude,
      lng: position.longitude,
      pincode: placemark?.postalCode,
    );
  }
}
