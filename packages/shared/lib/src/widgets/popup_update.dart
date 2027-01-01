import 'package:flutter/material.dart';

import '../models/versi_minimum.dart';
import '../update/unduh_update.dart';

/// Popup update: muncul sekali saat aplikasi dibuka kalau backend
/// mengumumkan versi terbaru + URL APK. [wajib] menyembunyikan tombol
/// "Nanti" untuk update yang tidak boleh ditunda.
Future<void> tampilkanPopupUpdate(
  BuildContext context, {
  required CekVersi cek,
  bool wajib = false,
  UnduhUpdate? pengunduh,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !wajib,
    builder: (context) => _PopupUpdate(
      cek: cek,
      wajib: wajib,
      pengunduh: pengunduh ?? UnduhUpdate(),
    ),
  );
}

class _PopupUpdate extends StatefulWidget {
  const _PopupUpdate({
    required this.cek,
    required this.wajib,
    required this.pengunduh,
  });

  final CekVersi cek;
  final bool wajib;
  final UnduhUpdate pengunduh;

  @override
  State<_PopupUpdate> createState() => _PopupUpdateState();
}

class _PopupUpdateState extends State<_PopupUpdate> {
  bool _mengunduh = false;
  double? _progres;
  String? _galat;

  Future<void> _update() async {
    setState(() {
      _mengunduh = true;
      _progres = null;
      _galat = null;
    });
    try {
      await widget.pengunduh.unduhDanInstall(
        widget.cek.urlUnduh,
        onProgres: (progres) {
          if (mounted) setState(() => _progres = progres);
        },
      );
      // Installer Android sudah terbuka di atas aplikasi. Dialog ditutup
      // supaya setelah install selesai user kembali ke aplikasi bersih.
      if (mounted) Navigator.of(context).pop();
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() {
        _mengunduh = false;
        _galat = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cek = widget.cek;
    return PopScope(
      canPop: !widget.wajib && !_mengunduh,
      child: AlertDialog(
        icon: const Icon(Icons.system_update, color: Color(0xFF75BF26)),
        title: const Text('Update tersedia'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Versi ${cek.versiTerbaru} sudah tersedia, versi kamu '
              '${cek.versiSaatIni}. Update langsung menimpa aplikasi ini, '
              'data kamu tetap aman, tidak perlu hapus aplikasi.',
            ),
            if (_mengunduh) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _progres),
              const SizedBox(height: 8),
              Text(
                _progres == null
                    ? 'Mengunduh update...'
                    : 'Mengunduh update ${(_progres! * 100).round()}%',
                textAlign: TextAlign.center,
              ),
            ],
            if (_galat != null) ...[
              const SizedBox(height: 12),
              Text(
                _galat!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
        actions: [
          if (!widget.wajib)
            TextButton(
              key: const Key('update-nanti'),
              onPressed: _mengunduh
                  ? null
                  : () => Navigator.of(context).pop(),
              child: const Text('Nanti'),
            ),
          FilledButton(
            key: const Key('update-sekarang'),
            onPressed: _mengunduh ? null : _update,
            child: Text(_galat == null ? 'Update sekarang' : 'Coba lagi'),
          ),
        ],
      ),
    );
  }
}
