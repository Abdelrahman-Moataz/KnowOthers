// lib/cubits/rating_cubit.dart
import 'package:bloc/bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

part 'rating_state.dart';

class RatingCubit extends Cubit<RatingState> {
  RatingCubit() : super(RatingInitial());

  static const tagOptions = [
    'Respectful',
    'Trustworthy',
    'Funny',
    'Helpful',
    'Reliable',
    'Kind',
  ];

  static const categories = ['Personality', 'Morals', 'Attitude', 'Style'];

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String _docId(String raterId, String rateeId) => '${raterId}_$rateeId';

  /// Loads the rating I already gave this person, if any (to prefill).
  Future<void> loadMyRatingFor(String rateeId) async {
    emit(RatingLoading());
    try {
      final raterId = _auth.currentUser!.uid;
      final doc = await _firestore.collection('ratings').doc(_docId(raterId, rateeId)).get();
      final Map<String, double> existing = {};
      if (doc.exists) {
        for (final c in categories) {
          final v = doc.data()?[c.toLowerCase()];
          if (v is num) existing[c] = v.toDouble();
        }
      }
      final rawTags = doc.data()?['tags'];
      final tags = rawTags is List ? rawTags.map((e) => e.toString()).toList() : <String>[];
      emit(MyRatingLoaded(existing, tags));
    } catch (e) {
      emit(RatingError('Could not load your rating'));
    }
  }

  /// Saves (or updates) my rating of someone, then refreshes their averages.
  Future<void> submitRating(String rateeId, Map<String, double> scores,
      [List<String> tags = const [], String? groupId]) async {
    final raterId = _auth.currentUser!.uid;
    if (raterId == rateeId) {
      emit(const RatingError('You cannot rate yourself'));
      return;
    }
    emit(RatingLoading());
    try {
      final data = <String, dynamic>{
        'raterId': raterId,
        'rateeId': rateeId,
        'tags': tags,
        if (groupId != null) 'groupId': groupId,
        'timestamp': FieldValue.serverTimestamp(),
      };
      scores.forEach((k, v) => data[k.toLowerCase()] = v);

      await _firestore.collection('ratings').doc(_docId(raterId, rateeId)).set(data);

      // Recompute this person's averages so cards can show stars
      // without reading the whole ratings collection.
      final all = await _firestore
          .collection('ratings')
          .where('rateeId', isEqualTo: rateeId)
          .get();

      final tagCounts = <String, int>{};
      for (final doc in all.docs) {
        final t = doc.data()['tags'];
        if (t is List) {
          for (final x in t) {
            tagCounts[x.toString()] = (tagCounts[x.toString()] ?? 0) + 1;
          }
        }
      }

      final sums = <String, double>{};
      final counts = <String, int>{};
      for (final doc in all.docs) {
        for (final c in categories) {
          final v = doc.data()[c.toLowerCase()];
          if (v is num) {
            sums[c] = (sums[c] ?? 0) + v;
            counts[c] = (counts[c] ?? 0) + 1;
          }
        }
      }

      final categoryAvg = <String, double>{};
      double overall = 0;
      var counted = 0;
      for (final c in categories) {
        if ((counts[c] ?? 0) > 0) {
          final avg = sums[c]! / counts[c]!;
          categoryAvg[c.toLowerCase()] = double.parse(avg.toStringAsFixed(2));
          overall += avg;
          counted++;
        }
      }
      if (counted > 0) overall /= counted;

      await _firestore.collection('users').doc(rateeId).set({
        'ratingAvg': double.parse(overall.toStringAsFixed(2)),
        'ratingCount': all.docs.length,
        'categoryAvg': categoryAvg,
        'tagCounts': tagCounts,
      }, SetOptions(merge: true));

      await _firestore.collection('notifications').add({
        'toUserId': rateeId,
        'fromUserId': raterId,
        'title': 'New Rating!',
        'body': 'Someone just rated you.',
        'timestamp': FieldValue.serverTimestamp(),
      });

      emit(RatingSubmitted());
    } catch (e) {
      emit(RatingError('Rating failed: $e'));
    }
  }

  /// Average stars for my own profile page.
  Future<void> fetchMyAverages() async {
    emit(RatingLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      final rawAvg = data['categoryAvg'];
      final avg = <String, double>{};
      if (rawAvg is Map) {
        rawAvg.forEach((k, v) {
          if (v is num) avg[k.toString()] = v.toDouble();
        });
      }
      emit(MyAveragesLoaded(
        overall: (data['ratingAvg'] as num?)?.toDouble() ?? 0,
        count: (data['ratingCount'] as num?)?.toInt() ?? 0,
        categoryAvg: avg,
      ));
    } catch (e) {
      emit(const RatingError('Failed to load ratings'));
    }
  }
}
