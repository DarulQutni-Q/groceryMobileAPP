import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

/// Unduh APK rilis lalu serahkan ke installer Android.
///
/// Install menimpa aplikasi lama (data tetap) hanya berhasil kalau APK
/// baru package-nya sama, tanda tangan keystore-nya sama, dan
/// versionCode-nya lebih tinggi. Itu urusan pipeline rilis, bukan kode ini.
/// User tetap mengetuk konfirmasi install sekali, itu aturan Android
/// untuk APK di luar Play Store.
class UnduhUpdate {
  UnduhUpdate({Dio? dio, MethodChannel? channel})
    : _dio = dio ?? Dio(),
      _channel = channel ?? const MethodChannel('gardenmart/update');

  final Dio _dio;
  final MethodChannel _channel;

  /// Unduh [url] ke cache aplikasi, laporkan progres 0..1 (null kalau
  /// ukuran file tidak diketahui server), lalu buka installer Android.
  /// Galat apa pun dilempar sebagai [StateError] berbahasa Indonesia.
  Future<void> unduhDanInstall(
    String url, {
    void Function(double? progres)? onProgres,
  }) async {
    if (!Platform.isAndroid) {
      throw StateError('Update APK hanya tersedia di Android');
    }
    final cacheDir = await _channel.invokeMethod<String>('cacheDir');
    if (cacheDir == null || cacheDir.isEmpty) {
      throw StateError('Folder cache tidak tersedia');
    }
    final tujuan = '$cacheDir/update.apk';
    try {
      await _dio.download(
        url,
        tujuan,
        onReceiveProgress: (terima, total) {
          onProgres?.call(total > 0 ? terima / total : null);
        },
        options: Options(followRedirects: true, maxRedirects: 5),
      );
    } on DioException {
      throw StateError('Unduhan gagal, periksa koneksi lalu coba lagi');
    }
    final file = File(tujuan);
    if (!await file.exists() || await file.length() == 0) {
      throw StateError('File update kosong, coba lagi');
    }
    try {
      await _channel.invokeMethod<void>('installApk', {'path': tujuan});
    } on PlatformException catch (e) {
      throw StateError(e.message ?? 'Installer tidak dapat dibuka');
    }
  }
}
