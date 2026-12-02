// lib/cubits/discovery_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import '../services/location_service.dart';
import '../services/social_service.dart';

part 'discovery_state.dart';

class NearbyUser {
  final AppUser user;

  /// Distance from me in km, or null when it cannot be computed
  /// (my location is off, or the other user is not sharing theirs).
  final double? distanceKm;

  const NearbyUser({required this.user, this.distanceKm});
}

class DiscoveryCubit extends Cubit<DiscoveryState> {
  DiscoveryCubit() : super(DiscoveryInitial());

  /// The circle ladder in km. -1 means "everywhere".
  static const List<double> radiusSteps = [2, 5, 10, 25, 50, 100, -1];
  static const int defaultRadiusIndex = 1; // 5 km

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _location = LocationService();

  List<NearbyUser> _all = [];
  bool _myLocationOn = false;
  int _radiusIndex = defaultRadiusIndex;
  String _query = '';

  int get radiusIndex => _radiusIndex;
  double get currentRadius => radiusSteps[_radiusIndex];
  bool get canExpand => _radiusIndex < radiusSteps.length - 1;

  String radiusLabel(double km) => km < 0 ? 'Everywhere' : '${km.toInt()} km';

  Future<void> load() async {
    emit(DiscoveryLoading());
    try {
      final me = _auth.currentUser;
      if (me == null) {
        emit(const DiscoveryError('Not signed in'));
        return;
      }

      // My profile: do I share my location?
      final mySnap = await _firestore.collection('users').doc(me.uid).get();
      _myLocationOn = mySnap.data()?['locationShared'] == true;

      double? myLat;
      double? myLng;
      if (_myLocationOn) {
        final pos = await _location.getCurrentPosition();
        if (pos != null) {
          myLat = pos.lat;
          myLng = pos.lng;
          // Keep my stored position fresh so others see me correctly.
          await _firestore.collection('users').doc(me.uid).set({
            'lat': myLat,
            'lng': myLng,
          }, SetOptions(merge: true));
        } else {
          // Permission denied or GPS off: I see everyone, no distances.
          _myLocationOn = false;
        }
      }

      Set<String> hidden = {};
      try {
        hidden = await SocialService.instance.hiddenIds();
      } catch (_) {}
      final snap = await _firestore.collection('users').get();
      _all = snap.docs
          .map((d) => AppUser.fromMap(d.id, d.data()))
          .where((u) => u.id != me.uid && !hidden.contains(u.id))
          .map((u) {
        double? dist;
        if (myLat != null && myLng != null && u.locationShared && u.lat != null && u.lng != null) {
          dist = _location.distanceKm(myLat, myLng, u.lat!, u.lng!);
        }
        return NearbyUser(user: u, distanceKm: dist);
      }).toList();

      _all.sort((a, b) {
        if (a.distanceKm == null && b.distanceKm == null) return 0;
        if (a.distanceKm == null) return 1; // location-off users last
        if (b.distanceKm == null) return -1;
        return a.distanceKm!.compareTo(b.distanceKm!);
      });

      _emitLoaded();
    } catch (e) {
      emit(DiscoveryError('Could not load people: $e'));
    }
  }

  void search(String query) {
    _query = query.trim().toLowerCase();
    _emitLoaded();
  }

  /// Enlarge the circle one step (called from the empty state).
  void expandRadius() {
    if (!canExpand) return;
    _radiusIndex++;
    _emitLoaded();
  }

  void setRadiusIndex(int i) {
    _radiusIndex = i.clamp(0, radiusSteps.length - 1);
    _emitLoaded();
  }

  void _emitLoaded() {
    final radius = radiusSteps[_radiusIndex];
    var visible = _all.where((n) {
      // Everyone is shown when my own location is off:
      // the app cannot compute "near me", and people who
      // keep location off appear to everyone anyway.
      if (!_myLocationOn) return true;
      if (radius < 0) return true; // "Everywhere"
      if (n.distanceKm == null) {
        // Users with location off are visible to everyone.
        return true;
      }
      return n.distanceKm! <= radius;
    });

    if (_query.isNotEmpty) {
      visible = visible.where((n) => n.user.name.toLowerCase().contains(_query));
    }

    final list = visible.toList();
    emit(DiscoveryLoaded(
      people: list,
      radiusIndex: _radiusIndex,
      radiusLabelText: radiusLabel(radius),
      myLocationOn: _myLocationOn,
      canExpand: canExpand,
      nextRadiusLabel: canExpand ? radiusLabel(radiusSteps[_radiusIndex + 1]) : null,
    ));
  }
}
