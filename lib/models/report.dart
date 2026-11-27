import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';

class StatusStep {
  final String label;
  final DateTime? at;
  StatusStep({required this.label, this.at});
}

class Report {
  final String id;
  final String title;
  final String description;
  final String address;
  final String status; // terkirim | dijadwalkan | selesai
  final bool priority;
  final bool anonymous;
  final String reporterUid;
  final String reporterName;
  final double lat;
  final double lng;
  final int upvotes;
  final DateTime? createdAt;
  final String? photoBase64;
  final List<StatusStep> history;

  Report({
    required this.id,
    required this.title,
    required this.description,
    required this.address,
    required this.status,
    required this.priority,
    required this.anonymous,
    required this.reporterUid,
    required this.reporterName,
    required this.lat,
    required this.lng,
    required this.upvotes,
    required this.createdAt,
    required this.photoBase64,
    required this.history,
  });

  factory Report.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final rawHistory = (d['history'] as List?) ?? [];
    final history = rawHistory
        .whereType<Map>()
        .map((m) => StatusStep(
              label: (m['label'] ?? '').toString(),
              at: (m['at'] as Timestamp?)?.toDate(),
            ))
        .toList();

    return Report(
      id: doc.id,
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      address: d['address'] ?? '',
      status: d['status'] ?? 'terkirim',
      priority: d['priority'] ?? false,
      anonymous: d['anonymous'] ?? false,
      reporterUid: d['reporterUid'] ?? '',
      reporterName: d['reporterName'] ?? '',
      lat: (d['lat'] ?? 0).toDouble(),
      lng: (d['lng'] ?? 0).toDouble(),
      upvotes: (d['upvotes'] ?? 0).toInt(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      photoBase64: d['photoBase64'] as String?,
      history: history,
    );
  }

  Color get color {
    if (priority) return AppColors.red;
    if (status == 'selesai') return AppColors.green;
    if (status == 'dijadwalkan') return AppColors.blue;
    return AppColors.yellow;
  }

  String get label {
    if (priority) return 'Prioritas tinggi';
    if (status == 'selesai') return 'Selesai';
    if (status == 'dijadwalkan') return 'Dijadwalkan';
    return 'Terkirim';
  }

  String get reporterLabel =>
      (anonymous || reporterName.isEmpty) ? 'anonim' : reporterName;
}

String timeAgo(DateTime? t) {
  if (t == null) return 'baru saja';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inHours < 1) return '${d.inMinutes} menit lalu';
  if (d.inDays < 1) return '${d.inHours} jam lalu';
  if (d.inDays < 7) return '${d.inDays} hari lalu';
  return '${(d.inDays / 7).floor()} minggu lalu';
}

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

String formatDate(DateTime? t) {
  if (t == null) return '';
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${_bulan[t.month - 1]} ${t.year}, $h:$m';
}