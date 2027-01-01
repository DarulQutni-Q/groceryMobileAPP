import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:grocery_shared/shared.dart';

import '../application/auth_provider.dart';

/// Gerbang versi: sekali jalan saat aplikasi dibuka, cek /versi-minimum.
/// Di bawah versi minimum = layar blokir. Ada versi terbaru tapi belum
/// wajib = popup update yang bisa ditunda. Galat apa pun (offline,
/// server mati) = fail-open, aplikasi jalan seperti biasa.
class GerbangVersi extends ConsumerStatefulWidget {
  const GerbangVersi({
    super.key,
    required this.aplikasi,
    required this.versiSaatIni,
    required this.child,
    this.api,
  });

  final String aplikasi;
  final String versiSaatIni;
  final Widget child;

  /// Diisi hanya di tes (stub VersiApi); produksi memakai apiClientProvider.
  final VersiApi? api;

  @override
  ConsumerState<GerbangVersi> createState() => _GerbangVersiState();
}

class _GerbangVersiState extends ConsumerState<GerbangVersi> {
  CekVersi? _hasil;
  bool _popupSudahTampil = false;

  Future<void> _cek() async {
    final api = widget.api ?? VersiApi(ref.read(apiClientProvider));
    CekVersi? hasil;
    try {
      hasil = await api.cek(widget.aplikasi, widget.versiSaatIni);
    } catch (_) {
      hasil = null;
    }
    if (!mounted) return;
    setState(() => _hasil = hasil);
    if (hasil != null &&
        !hasil.wajibUpdate &&
        hasil.adaVersiBaru &&
        !_popupSudahTampil) {
      _popupSudahTampil = true;
      // Tunggu frame pertama aplikasi tampil, baru popup di atasnya.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) tampilkanPopupUpdate(context, cek: hasil!);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_cek);
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    if (hasil == null || !hasil.wajibUpdate) return widget.child;
    return LayarVersiKedaluwarsa(
      versiSaatIni: widget.versiSaatIni,
      versiMinimum: hasil.versiMinimum,
      onPeriksaLagi: _cek,
      cek: hasil,
    );
  }
}
