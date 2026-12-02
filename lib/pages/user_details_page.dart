// lib/pages/user_details_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../cubits/rating_cubit.dart';
import '../models/app_user.dart';

class UserDetailsPage extends StatefulWidget {
  final AppUser user;
  final double? distanceKm;

  const UserDetailsPage({super.key, required this.user, this.distanceKm});

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  final Map<String, double> _scores = {
    for (final c in RatingCubit.categories) c: 3,
  };

  @override
  void initState() {
    super.initState();
    context.read<RatingCubit>().loadMyRatingFor(widget.user.id);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return BlocListener<RatingCubit, RatingState>(
      listener: (context, state) {
        if (state is MyRatingLoaded && state.existing.isNotEmpty) {
          setState(() => _scores.addAll(state.existing));
        }
        if (state is RatingSubmitted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Rating submitted!')),
          );
          Navigator.pop(context, true);
        }
        if (state is RatingError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(user.name)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 64,
                backgroundImage:
                    user.photoUrl != null && user.photoUrl!.isNotEmpty
                        ? NetworkImage(user.photoUrl!)
                        : const AssetImage('assets/default_profile.png')
                            as ImageProvider,
              ),
            ).animate().scale(),
            const SizedBox(height: 12),
            Center(
              child: Text(
                user.name,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...List.generate(5, (i) {
                    final filled = user.ratingAvg >= i + 0.5;
                    return Icon(filled ? Icons.star : Icons.star_border,
                        size: 20, color: Colors.amber);
                  }),
                  const SizedBox(width: 6),
                  Text(
                    user.ratingCount == 0
                        ? 'No ratings yet'
                        : '${user.ratingAvg.toStringAsFixed(1)} from ${user.ratingCount} ratings',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
            if (widget.distanceKm != null) ...[
              const SizedBox(height: 8),
              Center(
                child: Chip(
                  avatar: const Icon(Icons.place, size: 16),
                  label: Text(widget.distanceKm! < 1
                      ? '${(widget.distanceKm! * 1000).round()} m away'
                      : '${widget.distanceKm!.toStringAsFixed(1)} km away'),
                ),
              ),
            ],
            const SizedBox(height: 28),
            const Text(
              'Rate this person',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Only rate people you actually know. Be fair - they can rate you too.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ...RatingCubit.categories.map(
              (c) => _StarCategory(
                label: c,
                value: _scores[c]!,
                onChanged: (v) => setState(() => _scores[c] = v),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  context
                      .read<RatingCubit>()
                      .submitRating(widget.user.id, _scores);
                },
                icon: const Icon(Icons.send),
                label: const Text('Submit Rating'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarCategory extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  const _StarCategory({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(5, (i) {
                final star = i + 1;
                return IconButton(
                  iconSize: 34,
                  onPressed: () => onChanged(star.toDouble()),
                  icon: Icon(
                    value >= star ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
