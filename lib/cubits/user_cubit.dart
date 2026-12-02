// lib/cubits/user_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

import '../services/location_service.dart';

part 'user_state.dart';

class UserCubit extends Cubit<UserState> {
  UserCubit() : super(UserInitial());
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _location = LocationService();

  /// Saves the profile photo inside the user's own Firestore doc as base64.
  /// The picker already resized it (see ProfilePage), so it stays small.
  Future<void> uploadProfilePic(XFile image) async {
    emit(UserLoading());
    try {
      final userId = _auth.currentUser!.uid;
      final bytes = await image.readAsBytes();
      // Firestore documents are limited to 1 MiB; keep the photo well under.
      if (bytes.length > 300 * 1024) {
        emit(const UserError('Photo is too large. Pick a smaller one.'));
        return;
      }
      final b64 = base64Encode(bytes);
      await _firestore.collection('users').doc(userId).set({
        'photoBase64': b64,
      }, SetOptions(merge: true));
      emit(UserProfileUpdated(b64));
    } catch (e) {
      emit(UserError('Upload failed: $e'));
    }
  }

  Future<void> updateName(String name) async {
    try {
      final userId = _auth.currentUser!.uid;
      await _firestore.collection('users').doc(userId).set({
        'name': name.trim(),
      }, SetOptions(merge: true));
      emit(UserNameUpdated(name.trim()));
    } catch (e) {
      emit(UserError('Could not update name: $e'));
    }
  }

  /// Turns location sharing on or off.
  ///
  /// On: we take the current position and save it, so people nearby
  /// can find me. Off: my position is cleared and I am shown to
  /// everyone without a distance.
  Future<void> setLocationSharing(bool enabled) async {
    emit(UserLoading());
    try {
      final userId = _auth.currentUser!.uid;
      if (enabled) {
        final pos = await _location.getCurrentPosition();
        if (pos == null) {
          emit(const UserError(
              'Location permission was not granted. Enable it in settings, then try again.'));
          return;
        }
        await _firestore.collection('users').doc(userId).set({
          'locationShared': true,
          'lat': pos.lat,
          'lng': pos.lng,
        }, SetOptions(merge: true));
        emit(const LocationSharingChanged(true));
      } else {
        await _firestore.collection('users').doc(userId).set({
          'locationShared': false,
          'lat': FieldValue.delete(),
          'lng': FieldValue.delete(),
        }, SetOptions(merge: true));
        emit(const LocationSharingChanged(false));
      }
    } catch (e) {
      emit(UserError('Could not change location sharing: $e'));
    }
  }
}
