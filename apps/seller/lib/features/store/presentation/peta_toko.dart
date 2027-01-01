import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Titik default peta: Dewantara (sekitar Keude Krueng Geukueh), dipakai
/// kalau toko belum punya titik tersimpan. Ini BUKAN lokasi yang disimpan:
/// titik ini tidak pernah dikirim ke backend kalau seller tidak menggeser
/// peta (lihat _titik di TokoEditor yang tetap null sampai ada geseran).
const dewantaraDefault = LatLng(5.2443, 97.0248);

/// Peta OpenStreetMap dengan pin tengah: pin diam di tengah layar,
/// koordinatnya mengikuti posisi peta saat digeser. Dipakai di formulir
/// Info Toko supaya seller bisa menandai lokasi tokonya sendiri.
///
/// OpenStreetMap tidak butuh API key, jadi peta tetap tampil di APK
/// rilis hasil build CI.
class PetaToko extends StatefulWidget {
  const PetaToko({super.key, required this.initial, this.onPointChanged});
  final LatLng initial;
  final void Function(LatLng point)? onPointChanged;

  @override
  State<PetaToko> createState() => _PetaTokoState();
}

class _PetaTokoState extends State<PetaToko> {
  late var _pin = widget.initial;

  /// Di widget test tile OpenStreetMap tidak diunduh. Sebagai gantinya
  /// tampil placeholder polos supaya teks koordinat tetap bisa dites.
  static bool get _isTest => Platform.environment['FLUTTER_TEST'] == 'true';

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    if (camera.center == _pin) return;
    setState(() => _pin = camera.center);
    if (hasGesture) widget.onPointChanged?.call(camera.center);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 240,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              if (_isTest)
                Container(color: const Color(0xFFE8F5E9))
              else
                FlutterMap(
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
                      userAgentPackageName: 'com.daerul.seller',
                    ),
                    const RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
              const Center(
                child: Icon(Icons.location_on, size: 40, color: Color(0xFFDC043A)),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Titik: ${_pin.latitude.toStringAsFixed(5)}, '
        '${_pin.longitude.toStringAsFixed(5)}',
        style: const TextStyle(fontSize: 13, color: Colors.black54),
      ),
    ],
  );
}
