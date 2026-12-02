import 'package:flutter/foundation.dart' show kIsWeb;
// lib/cubits/auth_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  // ---------- EMAIL / PASSWORD ----------
  Future<void> signUp(String email, String password, String name) async {
    emit(AuthLoading());
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password.trim());
      await _saveUserProfile(cred.user!, name: name);
      emit(AuthSuccess());
    } on FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'Signup failed'));
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(AuthLoading());
    try {
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password.trim());
      emit(AuthSuccess());
    } on FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'Sign-in failed'));
    }
  }

  // ---------- GOOGLE SIGN-IN ----------
  Future<void> signInWithGoogle() async {
    emit(AuthLoading());
    try {
      if (kIsWeb) {
        final webCred = await _auth.signInWithPopup(GoogleAuthProvider());
        await _saveUserProfile(
          webCred.user!,
          name: webCred.user!.displayName,
          photoUrl: webCred.user!.photoURL,
        );
        emit(AuthSuccess());
        return;
      }
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        emit(AuthError('Google sign-in cancelled'));
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCred = await _auth.signInWithCredential(credential);
      await _saveUserProfile(
        userCred.user!,
        name: googleUser.displayName,
        photoUrl: googleUser.photoUrl,
      );

      emit(AuthSuccess());
    } on FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'Google sign-in failed'));
    } catch (e) {
      emit(AuthError('Unexpected error: $e'));
    }
  }

  // ---------- COMMON PROFILE SAVE ----------
  Future<void> _saveUserProfile(User user,
      {String? name, String? photoUrl}) async {
    final ref = _firestore.collection('users').doc(user.uid);
    final existing = await ref.get();
    if (existing.exists) {
      // Never reset an existing profile (ratings, location setting).
      final data = existing.data() ?? {};
      final patch = <String, dynamic>{};
      if ((data['name'] ?? '').toString().isEmpty) {
        patch['name'] = name ?? user.displayName ?? 'Anonymous';
      }
      if ((data['email'] ?? '').toString().isEmpty && user.email != null) {
        patch['email'] = user.email;
      }
      if (patch.isNotEmpty) await ref.set(patch, SetOptions(merge: true));
      return;
    }
    await ref.set({
      'name': name ?? user.displayName ?? 'Anonymous',
      'email': user.email ?? '',
      'photoUrl': photoUrl ?? user.photoURL ?? '',
      'locationShared': false,
      'ratingAvg': 0,
      'ratingCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _auth.signOut();
    emit(AuthInitial());
  }
}