import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';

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
  });

  factory Report.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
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
