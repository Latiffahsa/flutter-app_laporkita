import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';
import '../services/report_service.dart';
import 'login_screen.dart' show fieldDecoration;

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  static const _types = [
    'Jalan berlubang',
    'Lampu jalan mati',
    'Genangan / banjir',
    'Lainnya',
  ];
  static const _defaultCenter = LatLng(-7.7956, 110.3695);

  final _mapController = MapController();
  final _desc = TextEditingController();

  String? _type;
  LatLng _pos = _defaultCenter;
  String _address = 'Mencari lokasi...';
  bool _loadingLoc = true;
  bool _gpsActive = false;
  bool _hideIdentity = false;
  Uint8List? _photoBytes;
  String? _photoBase64;
  bool _sending = false;

  bool get _isGuest => FirebaseAuth.instance.currentUser?.isAnonymous ?? true;

  String get _coordText =>
      '${_pos.latitude.toStringAsFixed(5)}, ${_pos.longitude.toStringAsFixed(5)}';

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<LatLng?> _currentLatLng() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<void> _initLocation() async {
    final p = await _currentLatLng();
    if (!mounted) return;
    setState(() {
      if (p != null) {
        _pos = p;
        _gpsActive = true;
      }
      _loadingLoc = false;
    });
    _updateAddress();
  }

  Future<void> _useMyLocation() async {
    final p = await _currentLatLng();
    if (!mounted) return;
    if (p == null) {
      _toast('Lokasi tidak tersedia. Cek GPS dan izin lokasi.');
      return;
    }
    setState(() {
      _pos = p;
      _gpsActive = true;
    });
    _mapController.move(p, 16);
    _updateAddress();
  }

  Future<void> _updateAddress() async {
    try {
      final list = await Geocoding().placemarkFromCoordinates(
        _pos.latitude,
        _pos.longitude,
      );
      if (list.isNotEmpty) {
        final p = list.first;
        final text = [
          p.street,
          p.subLocality,
          p.locality,
        ].whereType<String>().where((e) => e.isNotEmpty).join(', ');
        if (mounted)
          setState(() => _address = text.isEmpty ? _coordText : text);
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _address = _coordText);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 700,
        imageQuality: 40,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 400 * 1024) {
        _toast('Foto terlalu besar, coba foto lain.');
        return;
      }
      setState(() {
        _photoBytes = bytes;
        _photoBase64 = base64Encode(bytes);
      });
    } catch (e) {
      _toast('Gagal mengambil foto: $e');
    }
  }

  void _photoSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_type == null) {
      _toast('Pilih jenis masalah dulu.');
      return;
    }
    if (_desc.text.trim().length < 10) {
      _toast('Keterangan minimal 10 karakter.');
      return;
    }
    setState(() => _sending = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final anon = user.isAnonymous || _hideIdentity;
      await ReportService().addReport(
        title: _type!,
        description: _desc.text.trim(),
        address: _address,
        lat: _pos.latitude,
        lng: _pos.longitude,
        anonymous: anon,
        reporterUid: user.uid,
        reporterName: anon ? 'Anonim' : (user.displayName ?? 'Warga'),
        photoBase64: _photoBase64,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      _toast('Gagal mengirim laporan: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat laporan')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Jenis masalah', style: TextStyle(fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _types
                          .map(
                            (t) => ChoiceChip(
                              label: Text(t),
                              selected: _type == t,
                              onSelected: (_) => setState(() => _type = t),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Lokasi (geser peta untuk menyesuaikan)',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 180,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _loadingLoc
                            ? const Center(child: CircularProgressIndicator())
                            : Stack(
                                children: [
                                  FlutterMap(
                                    mapController: _mapController,
                                    options: MapOptions(
                                      initialCenter: _pos,
                                      initialZoom: 16,
                                      onPositionChanged: (camera, _) {
                                        _pos = camera.center;
                                      },
                                      onMapEvent: (e) {
                                        if (e is MapEventMoveEnd) {
                                          _updateAddress();
                                        }
                                      },
                                    ),
                                    children: [
                                      TileLayer(
                                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                        userAgentPackageName:
                                            'com.example.app_laporkita',
                                      ),
                                    ],
                                  ),
                                  const Center(
                                    child: Padding(
                                      padding: EdgeInsets.only(bottom: 36),
                                      child: Icon(
                                        Icons.location_on,
                                        color: AppColors.red,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          _gpsActive ? Icons.gps_fixed : Icons.gps_not_fixed,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _gpsActive ? '$_address · GPS aktif' : _address,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _useMyLocation,
                          child: const Text('Lokasiku'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('Keterangan', style: TextStyle(fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _desc,
                      maxLines: 4,
                      decoration: fieldDecoration(
                        'Jelaskan masalahnya dengan singkat',
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: _photoSheet,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: _photoBytes == null ? 56 : 180,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFCBD0D0)),
                        ),
                        child: _photoBytes == null
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.photo_camera_outlined,
                                    size: 18,
                                    color: Colors.black54,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Tambah foto (opsional)',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  _photoBytes!,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                    ),
                    if (_photoBytes != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => setState(() {
                            _photoBytes = null;
                            _photoBase64 = null;
                          }),
                          child: const Text('Hapus foto'),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (_isGuest)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Kamu melapor sebagai tamu (anonim). '
                          'Nama dan email tidak disimpan.',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      )
                    else
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Sembunyikan identitasku'),
                        subtitle: const Text(
                          'Namamu tidak tampil ke publik maupun admin',
                        ),
                        value: _hideIdentity,
                        onChanged: (v) => setState(() => _hideIdentity = v),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _sending ? null : _submit,
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Kirim laporan'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
