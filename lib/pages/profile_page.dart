// lib/pages/profile_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/rating_cubit.dart';
import '../cubits/user_cubit.dart';
import '../utils/avatar.dart';
import '../services/social_service.dart';
import '../models/app_user.dart';
import 'user_details_page.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/services.dart';

class ProfilePage extends StatefulWidget {
  final Function(bool) onThemeChanged;
  const ProfilePage({super.key, required this.onThemeChanged});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _nameController = TextEditingController();
  String? _photoUrl;
  String? _photoBase64;
  bool _isUploading = false;
  bool _darkMode = false;
  bool _locationShared = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    context.read<RatingCubit>().fetchMyAverages();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser!;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        _nameController.text = data['name'] ?? '';
        _photoUrl = data['photoUrl'] ?? data['profilePic'];
        _photoBase64 = data['photoBase64'];
        _locationShared = data['locationShared'] == true;
      });
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 70,
    );
    if (picked == null) return;
    setState(() => _isUploading = true);
    context.read<UserCubit>().uploadProfilePic(picked);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    return BlocListener<UserCubit, UserState>(
      listener: (context, state) {
        if (state is UserProfileUpdated) {
          setState(() {
            _photoBase64 = state.profilePicUrl;
            _isUploading = false;
          });
        }
        if (state is LocationSharingChanged) {
          setState(() => _locationShared = state.enabled);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(state.enabled
                ? 'Location sharing on - people near you can find you.'
                : 'Location sharing off - you appear to everyone without a distance.'),
          ));
        }
        if (state is UserError) {
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('My Profile')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 70,
                    backgroundImage: avatarProvider(
                        photoBase64: _photoBase64, photoUrl: _photoUrl),
                  ),
                  if (_isUploading)
                    const Positioned.fill(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFF4F46E5),
                      child: IconButton(
                        icon: const Icon(Icons.camera_alt,
                            size: 18, color: Colors.white),
                        onPressed: _pickAndUploadImage,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().scale(),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Name',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.save),
                  onPressed: () => context
                      .read<UserCubit>()
                      .updateName(_nameController.text),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(user.email ?? 'No email',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.place),
              title: const Text('Share my location'),
              subtitle: const Text(
                  'People near you will find you. Off: you appear to everyone, without a distance.'),
              value: _locationShared,
              onChanged: (v) =>
                  context.read<UserCubit>().setLocationSharing(v),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: const Text('Dark Mode'),
              value: _darkMode,
              onChanged: (v) {
                setState(() => _darkMode = v);
                widget.onThemeChanged(v);
              },
            ),
            const Divider(),
            const Text('Share my profile',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Send this link or QR so people you know can find you and rate you.',
                style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 12),
            Center(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(8),
                child: QrImageView(
                  data: SocialService.profileLink(user.uid),
                  size: 180,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(SocialService.profileLink(user.uid),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12)),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: SocialService.profileLink(user.uid)));
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Link copied')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy link'),
            ),
            const Divider(),
            const _RequestsSection(),
            const Divider(),
            const SizedBox(height: 8),
            const Text('How people rate you',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            BlocBuilder<RatingCubit, RatingState>(
              builder: (context, state) {
                if (state is MyAveragesLoaded) {
                  return Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ...List.generate(5, (i) {
                            final filled = state.overall >= i + 0.5;
                            return Icon(
                                filled ? Icons.star : Icons.star_border,
                                size: 28,
                                color: Colors.amber);
                          }),
                          const SizedBox(width: 8),
                          Text(
                            state.count == 0
                                ? 'No ratings yet'
                                : '${state.overall.toStringAsFixed(1)} (${state.count} ratings)',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...RatingCubit.categories.map((c) {
                        final v = state.categoryAvg[c.toLowerCase()];
                        return ListTile(
                          dense: true,
                          title: Text(c),
                          trailing: Text(v == null
                              ? '-'
                              : v.toStringAsFixed(1)),
                        );
                      }),
                    ],
                  );
                }
                return const Text('No ratings yet');
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, '/reset'),
              child: const Text('Change Password'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                await context.read<AuthCubit>().signOut();
                nav.pushNamedAndRemoveUntil('/', (_) => false);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}


class _RequestsSection extends StatefulWidget {
  const _RequestsSection();
  @override
  State<_RequestsSection> createState() => _RequestsSectionState();
}

class _RequestsSectionState extends State<_RequestsSection> {
  List<AppUser>? _people;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ids = await SocialService.instance.incomingRequests();
      final docs = await Future.wait(ids.map((id) =>
          FirebaseFirestore.instance.collection('users').doc(id).get()));
      final list = [
        for (final d in docs)
          if (d.exists) AppUser.fromMap(d.id, d.data()!)
      ];
      if (mounted) setState(() => _people = list);
    } catch (_) {
      if (mounted) setState(() => _people = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Know requests',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        if (people == null)
          const Padding(
              padding: EdgeInsets.all(8), child: LinearProgressIndicator())
        else if (people.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No pending requests',
                  style: TextStyle(color: Colors.grey)))
        else
          ...people.map((u) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                    backgroundImage: avatarProvider(
                        photoBase64: u.photoBase64, photoUrl: u.photoUrl)),
                title: Text(u.name),
                subtitle: const Text('Says they know you'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => UserDetailsPage(user: u))).then((_) => _load()),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    onPressed: () async {
                      await SocialService.instance.accept(u.id);
                      _load();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    onPressed: () async {
                      await SocialService.instance.remove(u.id);
                      _load();
                    },
                  ),
                ]),
              )),
      ],
    );
  }
}
