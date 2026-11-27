import 'report_form_screen.dart';
import 'report_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/report.dart';
import '../services/report_service.dart';
import '../widgets/report_card.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _stream = ReportService().watchReports();
  Report? _selected;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Report>>(
      stream: _stream,
      builder: (context, snap) {
        final reports = snap.data ?? [];
        return Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: const LatLng(-7.7956, 110.3695),
                initialZoom: 13,
                onTap: (_, __) => setState(() => _selected = null),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.app_laporkita',
                ),
                MarkerLayer(
                  markers: reports
                      .map(
                        (r) => Marker(
                          point: LatLng(r.lat, r.lng),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () => setState(() => _selected = r),
                            child: Icon(
                              Icons.location_on,
                              color: r.color,
                              size: 40,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
            if (snap.hasError)
              Positioned(
                top: 40,
                left: 16,
                right: 16,
                child: Material(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text('Gagal memuat: ${snap.error}'),
                  ),
                ),
              ),
            Positioned(
              right: 16,
              bottom: _selected == null ? 24 : 130,
              child: FloatingActionButton.extended(
                onPressed: () async {
                  final ok = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportFormScreen()),
                  );
                  if (ok == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Laporan berhasil dikirim.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Lapor'),
              ),
            ),
            if (_selected != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: ReportCard(
                  report: _selected!,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ReportDetailScreen(reportId: _selected!.id),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
