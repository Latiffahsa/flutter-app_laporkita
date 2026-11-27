import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report.dart';

class ReportService {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('reports');

  Stream<List<Report>> watchReports() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Report.fromDoc).toList());
  }

  Stream<Report?> watchReport(String id) {
    return _col
        .doc(id)
        .snapshots()
        .map((d) => d.exists ? Report.fromDoc(d) : null);
  }

  Stream<bool> watchHasUpvoted(String id, String uid) {
    return _col
        .doc(id)
        .collection('upvotes')
        .doc(uid)
        .snapshots()
        .map((d) => d.exists);
  }

  Future<void> toggleUpvote(String id, String uid) async {
    final ref = _col.doc(id);
    final voteRef = ref.collection('upvotes').doc(uid);
    await _db.runTransaction((tx) async {
      final vote = await tx.get(voteRef);
      if (vote.exists) {
        tx.delete(voteRef);
        tx.update(ref, {'upvotes': FieldValue.increment(-1)});
      } else {
        tx.set(voteRef, {'createdAt': FieldValue.serverTimestamp()});
        tx.update(ref, {'upvotes': FieldValue.increment(1)});
      }
    });
  }

  Future<void> addReport({
    required String title,
    required String description,
    required String address,
    required double lat,
    required double lng,
    required bool anonymous,
    required String reporterUid,
    required String reporterName,
    String? photoBase64,
  }) async {
    await _col.add({
      'title': title,
      'description': description,
      'address': address,
      'lat': lat,
      'lng': lng,
      'status': 'terkirim',
      'priority': false,
      'upvotes': 0,
      'anonymous': anonymous,
      'reporterUid': reporterUid,
      'reporterName': reporterName,
      'photoBase64': photoBase64,
      'history': [
        {'label': 'Terkirim', 'at': Timestamp.now()},
      ],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
