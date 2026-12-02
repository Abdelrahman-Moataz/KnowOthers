import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/social_service.dart';
import '../utils/avatar.dart';
import 'user_details_page.dart';

/// Most trusted this week: average of ratings received in the last 7 days.
class BoardPage extends StatelessWidget {
  const BoardPage({super.key});

  Future<List<MapEntry<AppUser, double>>> _load() async {
    final since = DateTime.now().subtract(const Duration(days: 7));
    final snap = await FirebaseFirestore.instance
        .collection('ratings')
        .where('timestamp', isGreaterThan: Timestamp.fromDate(since))
        .get();
    final sums = <String, double>{};
    final counts = <String, int>{};
    for (final d in snap.docs) {
      final data = d.data();
      final ratee = data['rateeId'];
      if (ratee == null) continue;
      double total = 0;
      var n = 0;
      for (final c in ['personality', 'morals', 'attitude', 'style']) {
        final v = data[c];
        if (v is num) {
          total += v;
          n++;
        }
      }
      if (n == 0) continue;
      sums[ratee] = (sums[ratee] ?? 0) + total / n;
      counts[ratee] = (counts[ratee] ?? 0) + 1;
    }
    Set<String> hidden = {};
    try {
      hidden = await SocialService.instance.hiddenIds();
    } catch (_) {}
    final out = <MapEntry<AppUser, double>>[];
    for (final id in sums.keys) {
      if (hidden.contains(id)) continue;
      final u = await FirebaseFirestore.instance.collection('users').doc(id).get();
      if (!u.exists) continue;
      out.add(MapEntry(AppUser.fromMap(id, u.data()!), sums[id]! / counts[id]!));
    }
    out.sort((a, b) => b.value.compareTo(a.value));
    return out.take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Most trusted this week')),
      body: FutureBuilder<List<MapEntry<AppUser, double>>>(
        future: _load(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Could not load: ${snap.error}'));
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(
                child: Text('No ratings this week yet. Be the first.'));
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final u = list[i].key;
              return ListTile(
                leading: Stack(children: [
                  CircleAvatar(
                      backgroundImage: avatarProvider(
                          photoBase64: u.photoBase64, photoUrl: u.photoUrl)),
                ]),
                title: Text('${i + 1}. ${u.name}'),
                subtitle: Text('${list[i].value.toStringAsFixed(1)} this week'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => UserDetailsPage(user: u))),
              );
            },
          );
        },
      ),
    );
  }
}
