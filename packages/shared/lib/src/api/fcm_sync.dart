import 'dart:async';

import 'auth_api.dart';

/// Daftarkan perangkat ke FCM lalu kirim setiap Firebase Installation ID
/// (FID) yang diterbitkan ke backend.
///
/// API FCM modern tidak lagi memakai registration token: [register]
/// mendaftarkan instance aplikasi, dan [registeredTokens] mengalirkan
/// FID-nya. Stream itu broadcast tanpa replay, jadi listener WAJIB
/// dipasang sebelum [register] dipanggil, kalau tidak event FID awal
/// hilang dan token tidak pernah sampai ke backend.
///
/// Fungsi ini tidak pernah selesai selama stream hidup dan memang
/// dipanggil tanpa await; semua kegagalan ditelan supaya login tidak
/// pernah gagal karena push.
Future<void> syncFcmToken({
  required AuthApi api,
  required Future<void> Function() register,
  required Stream<String> registeredTokens,
}) async {
  final subscription = registeredTokens.listen((token) async {
    if (token.isEmpty) return;
    try {
      await api.updateFcmToken(token);
    } catch (_) {
      // Best-effort: FID berikutnya dikirim saat login berikutnya.
    }
  });
  try {
    await register();
  } catch (_) {
    // Firebase belum siap / tidak ada Play services: lewati diam-diam.
    await subscription.cancel();
    return;
  }
  await subscription.asFuture<void>();
}
