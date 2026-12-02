// lib/services/social_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum KnowStatus { none, outgoing, incoming, accepted }

class SocialService {
  SocialService._();
  static final instance = SocialService._();

  final _db = FirebaseFirestore.instance;
  String get _me => FirebaseAuth.instance.currentUser!.uid;

  /// Share link that opens a person's profile in the web app.
  static String profileLink(String uid) =>
      'https://b-fh-bbc87.web.app/?u=$uid';

  /// Same id for both directions: smaller uid first.
  static String pairId(String a, String b) =>
      a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  /// Both lookups at once (one round trip instead of two).
  Future<(KnowStatus, bool)> relationWith(String other) async {
    final res = await Future.wait([
      _db.collection('knows').doc(pairId(_me, other)).get(),
      _db.collection('blocks').doc('${_me}_$other').get(),
    ]);
    final know = res[0];
    final blocked = res[1].exists;
    if (!know.exists) return (KnowStatus.none, blocked);
    final d = know.data()!;
    if (d['status'] == 'accepted') return (KnowStatus.accepted, blocked);
    return (d['from'] == _me ? KnowStatus.outgoing : KnowStatus.incoming, blocked);
  }

  Future<KnowStatus> statusWith(String other) async {
    final doc = await _db.collection('knows').doc(pairId(_me, other)).get();
    if (!doc.exists) return KnowStatus.none;
    final d = doc.data()!;
    if (d['status'] == 'accepted') return KnowStatus.accepted;
    return d['from'] == _me ? KnowStatus.outgoing : KnowStatus.incoming;
  }

  Future<void> sendRequest(String other) async {
    await _db.collection('knows').doc(pairId(_me, other)).set({
      'from': _me,
      'to': other,
      'users': [_me, other],
      'status': 'pending',
      'timestamp': FieldValue.serverTimestamp(),
    });
    await _db.collection('notifications').add({
      'toUserId': other,
      'fromUserId': _me,
      'title': 'Someone says they know you',
      'body': 'Open the app to accept or ignore.',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> accept(String other) async {
    await _db.collection('knows').doc(pairId(_me, other)).update({
      'status': 'accepted',
    });
  }

  /// Decline an incoming request, cancel an outgoing one, or remove a link.
  Future<void> remove(String other) async {
    await _db.collection('knows').doc(pairId(_me, other)).delete();
  }

  /// Pending requests sent to me.
  Future<List<String>> incomingRequests() async {
    final snap = await _db
        .collection('knows')
        .where('to', isEqualTo: _me)
        .where('status', isEqualTo: 'pending')
        .get();
    return snap.docs.map((d) => d.data()['from'].toString()).toList();
  }

  Future<bool> isBlockedByMe(String other) async {
    final d = await _db.collection('blocks').doc('${_me}_$other').get();
    return d.exists;
  }

  /// Ids I blocked plus ids that blocked me. Hidden both ways.
  Future<Set<String>> hiddenIds() async {
    final mine =
        await _db.collection('blocks').where('blocker', isEqualTo: _me).get();
    final theirs =
        await _db.collection('blocks').where('blocked', isEqualTo: _me).get();
    return {
      ...mine.docs.map((d) => d.data()['blocked'].toString()),
      ...theirs.docs.map((d) => d.data()['blocker'].toString()),
    };
  }

  Future<void> block(String other) async {
    await _db.collection('blocks').doc('${_me}_$other').set({
      'blocker': _me,
      'blocked': other,
      'timestamp': FieldValue.serverTimestamp(),
    });
    try {
      await remove(other);
    } catch (_) {}
  }

  Future<void> unblock(String other) async {
    await _db.collection('blocks').doc('${_me}_$other').delete();
  }

  Future<void> report(String other, String reason) async {
    await _db.collection('reports').add({
      'reporter': _me,
      'reported': other,
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
