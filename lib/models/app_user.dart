// lib/models/app_user.dart
class AppUser {
  final String id;
  final String name;
  final String email;
  final String? photoUrl;
  final String? photoBase64;
  final double? lat;
  final double? lng;
  final bool locationShared;
  final double ratingAvg;
  final int ratingCount;
  final Map<String, double> categoryAvg;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.photoBase64,
    this.lat,
    this.lng,
    required this.locationShared,
    required this.ratingAvg,
    required this.ratingCount,
    required this.categoryAvg,
  });

  factory AppUser.fromMap(String id, Map<String, dynamic> data) {
    final rawAvg = data['categoryAvg'];
    final avg = <String, double>{};
    if (rawAvg is Map) {
      rawAvg.forEach((k, v) {
        if (v is num) avg[k.toString()] = v.toDouble();
      });
    }
    return AppUser(
      id: id,
      name: (data['name'] ?? 'Unknown').toString(),
      email: (data['email'] ?? '').toString(),
      photoUrl: (data['photoUrl'] ?? data['profilePic'])?.toString(),
      photoBase64: data['photoBase64']?.toString(),
      lat: (data['lat'] as num?)?.toDouble(),
      lng: (data['lng'] as num?)?.toDouble(),
      locationShared: data['locationShared'] == true,
      ratingAvg: (data['ratingAvg'] as num?)?.toDouble() ?? 0,
      ratingCount: (data['ratingCount'] as num?)?.toInt() ?? 0,
      categoryAvg: avg,
    );
  }
}
