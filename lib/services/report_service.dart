import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report.dart';

class ReportService {
  final _col = FirebaseFirestore.instance.collection('reports');

  Stream<List<Report>> watchReports() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Report.fromDoc).toList());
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
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
