import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../utils/avatar.dart';
import 'user_details_page.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});
  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  final _db = FirebaseFirestore.instance;
  String get _me => FirebaseAuth.instance.currentUser!.uid;
  List<QueryDocumentSnapshot<Map<String, dynamic>>>? _groups;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await _db.collection('groups').where('members', arrayContains: _me).get();
      if (mounted) setState(() => _groups = s.docs);
    } catch (e) {
      if (mounted) setState(() => _groups = []);
      _toast('Could not load groups: $e');
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _create() async {
    final c = TextEditingController();
    String type = 'Work';
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('New group'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(
              spacing: 8,
              children: ['Work', 'Gym', 'Neighbors', 'Other']
                  .map((t) => ChoiceChip(
                      label: Text(t),
                      selected: type == t,
                      onSelected: (_) => set(() {
                            type = t;
                            if (c.text.isEmpty && t != 'Other') c.text = t;
                          })))
                  .toList(),
            ),
            TextField(controller: c, decoration: const InputDecoration(labelText: 'Group name')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Create')),
          ],
        ),
      ),
    );
    if (name == null || name.isEmpty) return;
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final code = List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
    try {
      await _db.collection('groups').add({
        'name': name,
        'type': type,
        'ownerId': _me,
        'code': code,
        'members': [_me],
        'timestamp': FieldValue.serverTimestamp(),
      });
      _toast('Group created. Invite code: $code');
      _load();
    } catch (e) {
      _toast('Failed: $e');
    }
  }

  Future<void> _join() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join with code'),
        content: TextField(controller: c, textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Invite code')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim().toUpperCase()), child: const Text('Join')),
        ],
      ),
    );
    if (code == null || code.isEmpty) return;
    try {
      final s = await _db.collection('groups').where('code', isEqualTo: code).limit(1).get();
      if (s.docs.isEmpty) {
        _toast('No group with that code');
        return;
      }
      await s.docs.first.reference.update({'members': FieldValue.arrayUnion([_me])});
      _toast('Joined ${s.docs.first.data()['name']}');
      _load();
    } catch (e) {
      _toast('Failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
    return Scaffold(
      appBar: AppBar(title: const Text('Groups'), actions: [
        TextButton(onPressed: _join, child: const Text('Join')),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _create, icon: const Icon(Icons.add), label: const Text('New group')),
      body: groups == null
          ? const Center(child: CircularProgressIndicator())
          : groups.isEmpty
              ? const Center(
                  child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'No groups yet. Make one for work, the gym or your building, then share the invite code. Members can rate each other inside the group.',
                      textAlign: TextAlign.center),
                ))
              : ListView(
                  children: groups.map((g) {
                    final d = g.data();
                    final n = (d['members'] as List).length;
                    return ListTile(
                      leading: const Icon(Icons.groups),
                      title: Text(d['name'].toString()),
                      subtitle: Text('${d['type']} · $n members'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => GroupDetailPage(groupId: g.id))),
                    );
                  }).toList(),
                ),
    );
  }
}

class GroupDetailPage extends StatelessWidget {
  final String groupId;
  const GroupDetailPage({super.key, required this.groupId});

  Future<(Map<String, dynamic>, List<AppUser>)> _load() async {
    final db = FirebaseFirestore.instance;
    final g = await db.collection('groups').doc(groupId).get();
    final data = g.data()!;
    final users = <AppUser>[];
    for (final id in (data['members'] as List)) {
      final u = await db.collection('users').doc(id.toString()).get();
      if (u.exists) users.add(AppUser.fromMap(u.id, u.data()!));
    }
    return (data, users);
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!.uid;
    return FutureBuilder<(Map<String, dynamic>, List<AppUser>)>(
      future: _load(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return Scaffold(
              appBar: AppBar(),
              body: Center(
                  child: snap.hasError
                      ? Text('${snap.error}')
                      : const CircularProgressIndicator()));
        }
        final (data, users) = snap.data!;
        return Scaffold(
          appBar: AppBar(title: Text(data['name'].toString())),
          body: ListView(children: [
            ListTile(
              leading: const Icon(Icons.vpn_key),
              title: const Text('Invite code'),
              subtitle: SelectableText(data['code'].toString()),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text('Members. Tap to rate inside this group.',
                  style: TextStyle(color: Colors.grey)),
            ),
            ...users.where((u) => u.id != me).map((u) => ListTile(
                  leading: CircleAvatar(
                      backgroundImage: avatarProvider(
                          photoBase64: u.photoBase64, photoUrl: u.photoUrl)),
                  title: Text(u.name),
                  subtitle: Text(u.ratingCount == 0
                      ? 'No ratings yet'
                      : '${u.ratingAvg.toStringAsFixed(1)} (${u.ratingCount})'),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => UserDetailsPage(user: u, groupId: groupId))),
                )),
          ]),
        );
      },
    );
  }
}
