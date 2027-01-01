import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme.dart';

/// Titik default peta: Dewantara (sekitar Keude Krueng Geukueh), dipakai
/// kalau alamat belum punya titik tersimpan dan user belum memakai GPS.
/// Ini BUKAN lokasi palsu yang disimpan: titik ini tidak pernah dikirim
/// ke backend kalau user tidak menggeser peta atau memakai GPS.
const dewantaraDefault = LatLng(5.2443, 97.0248);

/// Peta OpenStreetMap dengan pin tengah: pin diam di tengah layar,
/// koordinatnya mengikuti posisi peta saat digeser. Dipakai di formulir
/// alamat dan di halaman pemilih titik GPS.
///
/// OpenStreetMap tidak butuh API key, jadi peta tetap tampil di APK
/// rilis hasil build CI. Google Maps sebelumnya blank di APK rilis
/// karena MAPS_API_KEY hanya ada di local.properties laptop.
class PetaAlamat extends StatefulWidget {
  const PetaAlamat({
    super.key,
    required this.initial,
    this.height = 280,
    this.onPointChanged,
    this.gpsOverride,
  });
  final LatLng initial;
  final double height;

  /// Dipanggil tiap posisi peta berubah. [byUser] true kalau perubahan
  /// berasal dari gestur user atau tombol GPS, false kalau dari kode
  /// (mis. pemindahan awal). Pemanggil memakai ini untuk tahu apakah
  /// titik boleh disimpan.
  final void Function(LatLng point, bool byUser)? onPointChanged;

  /// Diisi di tes untuk mensimulasikan GPS tanpa platform channel.
  /// null = lokasi tidak tersedia (izin ditolak / GPS mati).
  final Future<LatLng?> Function()? gpsOverride;

  @override
  State<PetaAlamat> createState() => _PetaAlamatState();
}

class _PetaAlamatState extends State<PetaAlamat> {
  final _controller = MapController();
  late final _pin = ValueNotifier<LatLng>(widget.initial);
  bool _gpsBusy = false;

  /// Di widget test tile OpenStreetMap tidak diunduh. Sebagai gantinya
  /// tampil placeholder polos supaya pin, tombol GPS, dan teks
  /// koordinat tetap bisa dites tanpa jaringan.
  static bool get _isTest => Platform.environment['FLUTTER_TEST'] == 'true';

  @override
  void dispose() {
    _controller.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _pakaiGps() async {
    if (_gpsBusy) return;
    setState(() => _gpsBusy = true);
    try {
      final target = widget.gpsOverride != null
          ? await widget.gpsOverride!()
          : await _gpsReal();
      if (!mounted) return;
      if (target == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Lokasi tidak tersedia. Periksa izin lokasi / GPS, atau '
              'geser peta manual untuk memindah pin.',
            ),
          ),
        );
        return;
      }
      _pin.value = target;
      widget.onPointChanged?.call(target, true);
      if (!_isTest) _controller.move(target, 16);
    } finally {
      if (mounted) setState(() => _gpsBusy = false);
    }
  }

  Future<LatLng?> _gpsReal() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      return null;
    }
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _pin.value = camera.center;
    // hasGesture membedakan geseran user dari move() programatik,
    // termasuk tombol GPS yang sudah melaporkan titiknya sendiri.
    if (hasGesture) widget.onPointChanged?.call(camera.center, true);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: widget.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Container(color: limePale),
              if (_isTest)
                const Center(
                  child: Text(
                    'Peta OpenStreetMap',
                    style: TextStyle(color: textGrey),
                  ),
                )
              else
                FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCenter: widget.initial,
                    initialZoom: 15,
                    minZoom: 3,
                    maxZoom: 19,
                    onPositionChanged: _onPositionChanged,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'com.gardenmart.gardenmart_customer',
                    ),
                    const RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
              const Center(
                child: IgnorePointer(
                  child: Icon(
                    Icons.location_pin,
                    size: 48,
                    color: dangerRed,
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
          Expanded(
            child: ValueListenableBuilder<LatLng>(
              valueListenable: _pin,
              builder: (context, point, _) => Text(
                key: const Key('peta-koordinat'),
                'Lat: ${point.latitude.toStringAsFixed(6)}, '
                'Lng: ${point.longitude.toStringAsFixed(6)}',
                style: const TextStyle(fontSize: 12, color: textGrey),
              ),
            ),
          ),
          TextButton.icon(
            key: const Key('peta-gps'),
            onPressed: _gpsBusy ? null : _pakaiGps,
            icon: const Icon(Icons.my_location, size: 18),
            label: Text(_gpsBusy ? 'Mencari...' : 'Gunakan Lokasi Saya'),
          ),
        ],
      ),
    ],
  );
}
