import 'package:flutter/material.dart';

import '../models/versi_minimum.dart';
import 'popup_update.dart';

/// Layar blokir force-update: tidak bisa ditutup, tidak ada tombol lanjut.
/// Aksi utamanya update langsung dari URL APK rilis (install menimpa,
/// data tetap). "Periksa lagi" untuk user yang sudah memperbarui APK
/// dari sumber lain. Tidak ada tautan toko karena aplikasi ini
/// didistribusikan sebagai APK langsung, bukan lewat Play Store.
class LayarVersiKedaluwarsa extends StatelessWidget {
  const LayarVersiKedaluwarsa({
    super.key,
    required this.versiSaatIni,
    required this.versiMinimum,
    required this.onPeriksaLagi,
    this.cek,
  });

  final String versiSaatIni;
  final String versiMinimum;
  final VoidCallback onPeriksaLagi;

  /// Hasil cek lengkap dari backend. Kalau URL APK terisi, layar ini
  /// menawarkan unduh + install langsung, bukan cuma menyuruh update.
  final CekVersi? cek;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.system_update, size: 64, color: Color(0xFF75BF26)),
              const SizedBox(height: 24),
              const Text(
                'Versi aplikasi sudah kedaluwarsa',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Versi kamu $versiSaatIni, versi minimum yang didukung '
                'adalah $versiMinimum. Perbarui aplikasi untuk melanjutkan.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: Colors.black54),
              ),
              const SizedBox(height: 24),
              if (cek != null && cek!.urlUnduh.isNotEmpty) ...[
                FilledButton(
                  key: const Key('versi-update-sekarang'),
                  onPressed: () =>
                      tampilkanPopupUpdate(context, cek: cek!, wajib: true),
                  child: const Text('Update sekarang'),
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton(
                key: const Key('versi-periksa-lagi'),
                onPressed: onPeriksaLagi,
                child: const Text('Periksa lagi'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
