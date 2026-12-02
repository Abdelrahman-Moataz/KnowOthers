// lib/utils/avatar.dart
import 'dart:convert';
import 'package:flutter/widgets.dart';

/// Picks the image to show for a user: the photo stored in Firestore
/// (base64), then a network URL (e.g. Google photo), then the default asset.
ImageProvider avatarProvider({String? photoBase64, String? photoUrl}) {
  if (photoBase64 != null && photoBase64.isNotEmpty) {
    try {
      return MemoryImage(base64Decode(photoBase64));
    } catch (_) {}
  }
  if (photoUrl != null && photoUrl.isNotEmpty) {
    if (photoUrl.startsWith('assets/')) return AssetImage(photoUrl);
    return NetworkImage(photoUrl);
  }
  return const AssetImage('assets/default_profile.png');
}
