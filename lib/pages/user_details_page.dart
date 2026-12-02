// lib/pages/user_details_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../cubits/rating_cubit.dart';
import '../models/app_user.dart';
import '../services/social_service.dart';
import '../utils/avatar.dart';

class UserDetailsPage extends StatefulWidget {
  final AppUser user;
  final double? distanceKm;
  final String? groupId;

  const UserDetailsPage(
      {super.key, required this.user, this.distanceKm, this.groupId});

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  final Map<String, double> _scores = {
    for (final c in RatingCubit.categories) c: 3,
  };
  final Set<String> _tags = {};
  KnowStatus? _status;
  bool _blockedByMe = false;
  bool _busy = false;

  Future<void> _loadRelation() async {
    try {
      final (st, bl) = await SocialService.instance.relationWith(widget.user.id);
      if (mounted) setState(() { _status = st; _blockedByMe = bl; });
    } catch (e) {
      if (mounted) setState(() => _status = KnowStatus.none);
    }
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      await _loadRelation();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _report() async {
    final reasons = ['Fake or impersonation', 'Harassment', 'Spam', 'Other'];
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Report this person'),
        children: reasons
            .map((r) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, r), child: Text(r)))
            .toList(),
      ),
    );
    if (reason == null) return;
    await _run(() => SocialService.instance.report(widget.user.id, reason),
        'Report sent. Thank you.');
  }

  Future<void> _toggleBlock() async {
    if (_blockedByMe) {
      await _run(() => SocialService.instance.unblock(widget.user.id), 'Unblocked');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Block ${widget.user.name}?'),
        content: const Text(
            'You will not see each other, and you cannot rate each other.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Block')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => SocialService.instance.block(widget.user.id), 'Blocked');
    // Blocked people disappear from the list, so go back and refresh it.
    if (mounted) Navigator.pop(context, true);
  }

  @override
  void initState() {
    super.initState();
    context.read<RatingCubit>().loadMyRatingFor(widget.user.id);
    _loadRelation();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return BlocListener<RatingCubit, RatingState>(
      listener: (context, state) {
        if (state is MyRatingLoaded && state.existing.isNotEmpty) {
          setState(() {
            _scores.addAll(state.existing);
            _tags.addAll(state.tags);
          });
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
        appBar: AppBar(title: Text(user.name), actions: [
          PopupMenuButton<String>(
            onSelected: (v) => v == 'report' ? _report() : _toggleBlock(),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'report', child: Text('Report')),
              PopupMenuItem(
                  value: 'block',
                  child: Text(_blockedByMe ? 'Unblock' : 'Block')),
            ],
          ),
        ]),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 64,
                backgroundImage: avatarProvider(
                    photoBase64: user.photoBase64, photoUrl: user.photoUrl),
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
            if (user.photoBase64 != null && user.photoBase64!.isNotEmpty)
              const Center(
                child: Chip(
                  avatar: Icon(Icons.verified, size: 16, color: Color(0xFF4F46E5)),
                  label: Text('Photo added', style: TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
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
            if (user.tagCounts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: (user.tagCounts.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                    .map((e) => Chip(
                          label: Text('${e.key} ${e.value}',
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 28),
            if (_status == null)
              const Center(child: CircularProgressIndicator())
            else if (_blockedByMe)
              const Text('You blocked this person. Unblock from the menu to interact.',
                  style: TextStyle(color: Colors.grey))
            else if (_status != KnowStatus.accepted && widget.groupId == null)
              _KnowCard(
                status: _status!,
                name: user.name,
                busy: _busy,
                onRequest: () => _run(
                    () => SocialService.instance.sendRequest(user.id),
                    'Request sent'),
                onCancel: () => _run(
                    () => SocialService.instance.remove(user.id), 'Request removed'),
                onAccept: () => _run(
                    () => SocialService.instance.accept(user.id), 'You know each other now'),
                onDecline: () => _run(
                    () => SocialService.instance.remove(user.id), 'Request declined'),
              )
            else ...[
            const Text(
              'Rate this person',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Rate only people you really know. Be fair, they can rate you too.',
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
            const SizedBox(height: 8),
            const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: RatingCubit.tagOptions
                  .map((t) => FilterChip(
                        label: Text(t),
                        selected: _tags.contains(t),
                        onSelected: (v) => setState(() {
                          v ? _tags.add(t) : _tags.remove(t);
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  context
                      .read<RatingCubit>()
                      .submitRating(widget.user.id, _scores, _tags.toList(), widget.groupId);
                },
                icon: const Icon(Icons.send),
                label: const Text('Submit Rating'),
              ),
            ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KnowCard extends StatelessWidget {
  final KnowStatus status;
  final String name;
  final bool busy;
  final VoidCallback onRequest, onCancel, onAccept, onDecline;
  const _KnowCard({
    required this.status,
    required this.name,
    required this.busy,
    required this.onRequest,
    required this.onCancel,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    String text;
    List<Widget> buttons;
    switch (status) {
      case KnowStatus.incoming:
        text = '$name says they know you. Accept to rate each other.';
        buttons = [
          ElevatedButton(onPressed: busy ? null : onAccept, child: const Text('Accept')),
          OutlinedButton(onPressed: busy ? null : onDecline, child: const Text('Decline')),
        ];
        break;
      case KnowStatus.outgoing:
        text = 'Request sent. You can rate $name after they accept.';
        buttons = [
          OutlinedButton(onPressed: busy ? null : onCancel, child: const Text('Cancel request')),
        ];
        break;
      default:
        text = 'You can rate $name only after you both confirm you know each other.';
        buttons = [
          ElevatedButton.icon(
            onPressed: busy ? null : onRequest,
            icon: const Icon(Icons.handshake),
            label: const Text('I know this person'),
          ),
        ];
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Wrap(spacing: 10, children: buttons),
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
