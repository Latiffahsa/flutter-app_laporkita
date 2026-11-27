import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';
import '../models/report.dart';
import '../services/report_service.dart';
import '../widgets/report_card.dart';

class ReportDetailScreen extends StatelessWidget {
  final String reportId;
  const ReportDetailScreen({super.key, required this.reportId});

  Widget _timeline(Report r) {
    final steps = r.history.isNotEmpty
        ? r.history
        : [StatusStep(label: 'Terkirim', at: r.createdAt)];
    final done = steps.any((s) => s.label.toLowerCase().contains('selesai'));

    Widget row(IconData icon, Color color, String title, String sub) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: color == Colors.black26
                          ? Colors.black45
                          : Colors.black87,
                    ),
                  ),
                  if (sub.isNotEmpty)
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in steps)
          row(Icons.check_circle, AppColors.primary, s.label, formatDate(s.at)),
        if (!done)
          row(
            Icons.radio_button_unchecked,
            Colors.black26,
            'Selesai',
            'Menunggu penanganan',
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = ReportService();
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail laporan')),
      body: StreamBuilder<Report?>(
        stream: service.watchReport(reportId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat: ${snap.error}'));
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final r = snap.data;
          if (r == null) {
            return const Center(child: Text('Laporan tidak ditemukan.'));
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 160,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(r.lat, r.lng),
                            initialZoom: 16,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.none,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.app_laporkita',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(r.lat, r.lng),
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.location_on,
                                    color: r.color,
                                    size: 40,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.title,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                StatusBadge(r),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 16,
                                  color: Colors.black45,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    r.address,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  size: 16,
                                  color: Colors.black45,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Dilaporkan oleh ${r.reporterLabel} · ${timeAgo(r.createdAt)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2F4F4),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                r.description,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                            if (r.photoBase64 != null &&
                                r.photoBase64!.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  base64Decode(r.photoBase64!),
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            const Text(
                              'Riwayat status',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _timeline(r),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: StreamBuilder<bool>(
                  stream: service.watchHasUpvoted(reportId, uid),
                  builder: (context, voteSnap) {
                    final voted = voteSnap.data ?? false;
                    return SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: voted
                          ? OutlinedButton.icon(
                              onPressed: () => _toggle(context, service, uid),
                              icon: const Icon(Icons.thumb_up_alt),
                              label: Text('Kamu mengalami ini (${r.upvotes})'),
                            )
                          : FilledButton.icon(
                              onPressed: () => _toggle(context, service, uid),
                              icon: const Icon(Icons.thumb_up_alt_outlined),
                              label: Text('Saya juga mengalami (${r.upvotes})'),
                            ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    ReportService service,
    String uid,
  ) async {
    try {
      await service.toggleUpvote(reportId, uid);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }
}
