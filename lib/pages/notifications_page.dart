import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('notifications')
            .where('toUserId', isEqualTo: me)
            .get(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Could not load: ${snap.error}'));
          }
          final docs = snap.data!.docs.toList()
            ..sort((a, b) {
              final ta = a.data()['timestamp'];
              final tb = b.data()['timestamp'];
              if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
              return 0;
            });
          if (docs.isEmpty) {
            return const Center(child: Text('Nothing yet'));
          }
          return ListView(
            children: docs.map((d) {
              final data = d.data();
              final ts = data['timestamp'];
              return ListTile(
                leading: const Icon(Icons.notifications),
                title: Text((data['title'] ?? '').toString()),
                subtitle: Text((data['body'] ?? '').toString()),
                trailing: ts is Timestamp
                    ? Text(_ago(ts.toDate()),
                        style: const TextStyle(color: Colors.grey, fontSize: 12))
                    : null,
              );
            }).toList(),
          );
        },
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    return '${d.inDays}d';
  }
}
