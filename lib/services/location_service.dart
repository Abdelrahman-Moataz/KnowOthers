// lib/services/location_service.dart
import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double lat;
  final double lng;
  const LocationResult(this.lat, this.lng);
}

class LocationService {
  /// Returns the current position, or null when the user
  /// denies permission or the location service is off.
  Future<LocationResult?> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    return LocationResult(pos.latitude, pos.longitude);
  }

  /// Distance in km between two points.
  double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2) / 1000.0;
  }
}
