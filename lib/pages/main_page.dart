// lib/pages/main_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../cubits/discovery_cubit.dart';
import '../models/app_user.dart';
import '../utils/avatar.dart';
import 'user_details_page.dart';
import 'notifications_page.dart';
import 'board_page.dart';
import 'groups_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<DiscoveryCubit>().load();
    _openSharedProfile();
    _searchController.addListener(() {
      context.read<DiscoveryCubit>().search(_searchController.text);
    });
  }

  static bool _linkHandled = false;

  Future<void> _openSharedProfile() async {
    if (_linkHandled) return;
    final uid = Uri.base.queryParameters['u'];
    if (uid == null || uid.isEmpty) return;
    _linkHandled = true;
    final me = FirebaseAuth.instance.currentUser;
    if (me == null || me.uid == uid) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!doc.exists || !mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UserDetailsPage(user: AppUser.fromMap(uid, doc.data()!)),
        ),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KnowOthers'),
        actions: [
          IconButton(
            tooltip: 'Most trusted this week',
            icon: const Icon(Icons.emoji_events),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BoardPage())),
          ),
          IconButton(
            tooltip: 'Groups',
            icon: const Icon(Icons.groups),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const GroupsPage())),
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const NotificationsPage())),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<DiscoveryCubit>().load(),
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search people...',
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Theme.of(context).cardColor,
              ),
            ).animate().fadeIn().slideY(),
          ),
          const _RadiusBar(),
          Expanded(
            child: BlocBuilder<DiscoveryCubit, DiscoveryState>(
              builder: (context, state) {
                if (state is DiscoveryLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is DiscoveryError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(state.message,
                            style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () =>
                              context.read<DiscoveryCubit>().load(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                if (state is DiscoveryLoaded) {
                  if (state.people.isEmpty) {
                    return _EmptyCircle(state: state);
                  }
                  return RefreshIndicator(
                    onRefresh: () => context.read<DiscoveryCubit>().load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: state.people.length + 1,
                      itemBuilder: (context, index) {
                        if (index == state.people.length) {
                          return _ExpandFooter(state: state);
                        }
                        final n = state.people[index];
                        return PersonCard(nearby: n)
                            .animate()
                            .fadeIn(delay: (index * 60).ms)
                            .slideX();
                      },
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RadiusBar extends StatelessWidget {
  const _RadiusBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DiscoveryCubit, DiscoveryState>(
      builder: (context, state) {
        if (state is! DiscoveryLoaded) return const SizedBox.shrink();
        final cubit = context.read<DiscoveryCubit>();
        if (!state.myLocationOn) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.location_off, size: 16, color: Colors.grey),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Your location is off - you see everyone, and everyone sees you.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          );
        }
        return SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: DiscoveryCubit.radiusSteps.length,
            itemBuilder: (context, i) {
              final selected = i == state.radiusIndex;
              final label = cubit.radiusLabel(DiscoveryCubit.radiusSteps[i]);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => cubit.setRadiusIndex(i),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _EmptyCircle extends StatelessWidget {
  final DiscoveryLoaded state;
  const _EmptyCircle({required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DiscoveryCubit>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.radar, size: 80, color: const Color(0xFFA5B4FC))
                .animate(onPlay: (c) => c.repeat())
                .scale(duration: 1200.ms, curve: Curves.easeInOut),
            const SizedBox(height: 20),
            Text(
              state.myLocationOn
                  ? 'No one new within ${state.radiusLabelText}'
                  : 'No people found yet',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              state.myLocationOn && state.canExpand
                  ? 'Enlarge the circle to see people a little further away.'
                  : 'Check back later as more people join.',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (state.myLocationOn && state.canExpand)
              ElevatedButton.icon(
                onPressed: cubit.expandRadius,
                icon: const Icon(Icons.zoom_out_map),
                label: Text('Enlarge the circle to ${state.nextRadiusLabel}'),
              ),
            if (state.myLocationOn && !state.canExpand)
              const Text('You already see everyone.',
                  style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class _ExpandFooter extends StatelessWidget {
  final DiscoveryLoaded state;
  const _ExpandFooter({required this.state});

  @override
  Widget build(BuildContext context) {
    if (!state.myLocationOn || !state.canExpand) {
      return const SizedBox(height: 40);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: OutlinedButton.icon(
        onPressed: () => context.read<DiscoveryCubit>().expandRadius(),
        icon: const Icon(Icons.zoom_out_map),
        label: Text('See further - enlarge to ${state.nextRadiusLabel}'),
      ),
    );
  }
}

class PersonCard extends StatelessWidget {
  final NearbyUser nearby;
  const PersonCard({super.key, required this.nearby});

  @override
  Widget build(BuildContext context) {
    final AppUser user = nearby.user;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => UserDetailsPage(
                user: user,
                distanceKm: nearby.distanceKm,
              ),
            ),
          );
          // Rated or blocked someone: refresh the list so it shows right away.
          if (changed == true && context.mounted) {
            context.read<DiscoveryCubit>().load();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundImage: avatarProvider(
                    photoBase64: user.photoBase64, photoUrl: user.photoUrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        ...List.generate(5, (i) {
                          final filled = user.ratingAvg >= i + 0.5;
                          return Icon(
                            filled ? Icons.star : Icons.star_border,
                            size: 16,
                            color: Colors.amber,
                          );
                        }),
                        const SizedBox(width: 6),
                        Text(
                          user.ratingCount == 0
                              ? 'No ratings yet'
                              : '${user.ratingAvg.toStringAsFixed(1)} (${user.ratingCount})',
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (nearby.distanceKm != null)
                    Chip(
                      avatar: const Icon(Icons.place, size: 14),
                      label: Text(
                        nearby.distanceKm! < 1
                            ? '${(nearby.distanceKm! * 1000).round()} m'
                            : '${nearby.distanceKm!.toStringAsFixed(1)} km',
                        style: const TextStyle(fontSize: 12),
                      ),
                      visualDensity: VisualDensity.compact,
                    )
                  else
                    const Chip(
                      avatar: Icon(Icons.location_off, size: 14),
                      label: Text('Location off',
                          style: TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                    ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
