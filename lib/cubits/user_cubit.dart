// lib/cubits/user_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../services/location_service.dart';

part 'user_state.dart';

class UserCubit extends Cubit<UserState> {
  UserCubit() : super(UserInitial());
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _storage = FirebaseStorage.instance;
  final _location = LocationService();

  Future<void> uploadProfilePic(XFile image) async {
    emit(UserLoading());
    try {
      final userId = _auth.currentUser!.uid;
      final ref = _storage.ref().child('profile_pics/$userId.jpg');
      await ref.putFile(File(image.path));
      final url = await ref.getDownloadURL();
      await _firestore.collection('users').doc(userId).set({
        'photoUrl': url,
      }, SetOptions(merge: true));
      emit(UserProfileUpdated(url));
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
