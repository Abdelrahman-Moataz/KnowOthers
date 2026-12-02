// lib/utils/avatar.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';

/// Picks the image to show for a user: the photo stored in Firestore
/// (base64), then a network URL (e.g. Google photo), then the default asset.
final Map<int, Uint8List> _decoded = {};

ImageProvider avatarProvider({String? photoBase64, String? photoUrl}) {
  if (photoBase64 != null && photoBase64.isNotEmpty) {
    try {
      // Decode once per photo, not on every rebuild.
      final key = photoBase64.hashCode ^ photoBase64.length;
      return MemoryImage(_decoded.putIfAbsent(key, () => base64Decode(photoBase64)));
    } catch (_) {}
  }
  if (photoUrl != null && photoUrl.isNotEmpty) {
    if (photoUrl.startsWith('assets/')) return AssetImage(photoUrl);
    return NetworkImage(photoUrl);
  }
  return const AssetImage('assets/default_profile.png');
}
