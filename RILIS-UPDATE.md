# Rilis APK dan popup update

Aplikasi customer dan seller bisa update langsung dari dalam aplikasi:
popup muncul, APK diunduh, Android memasang menimpa aplikasi lama.
Data tetap aman, tidak perlu hapus aplikasi. User tetap mengetuk
konfirmasi install sekali, itu aturan Android untuk APK di luar
Play Store.

## Syarat yang tidak bisa ditawar

Install menimpa hanya berhasil kalau APK baru:

1. Package name sama. Customer flavor dev package-nya
   `com.gardenmart.gardenmart_customer.dev`, seller
   `com.daerul.seller`. Jangan ganti flavor di tengah jalan.
2. Tanda tangan keystore sama. APK yang dibangun laptop berbeda
   dengan debug keystore masing-masing tanda tangannya beda dan
   Android menolak menimpa. Karena itu APK rilis hanya dibangun
   GitHub Actions dengan satu keystore bersama.
3. Build number lebih tinggi dari yang terpasang, dan versi depan
   (contoh 0.1.0 ke 0.1.1) naik supaya popup terpicu.

Konsekuensi sekali saja: HP yang sekarang terpasang APK debug-signed
hasil build laptop tidak bisa di-update menimpa oleh APK rilis
pertama. Pasang APK rilis pertama secara manual (hapus yang lama
sekali itu saja). Setelah itu semua update berikutnya lewat popup.

## Persiapan sekali saja oleh pemilik repo

1. Buat keystore rilis di laptop sendiri, simpan file dan
   password-nya di tempat aman. Keystore hilang berarti aplikasi
   yang sudah terpasang tidak bisa di-update menimpa lagi selamanya.

   ```bash
   keytool -genkeypair -v -keystore rilis.keystore -alias gardenmart \
     -keyalg RSA -keysize 2048 -validity 10000
   ```

2. Isi secret di GitHub repo, Settings, Secrets and variables,
   Actions. Jangan kirim keystore atau password lewat chat.

   - `KEYSTORE_BASE64`: hasil `base64 -w0 rilis.keystore`
   - `KEYSTORE_PASSWORD`: password keystore
   - `KEY_ALIAS`: alias, contoh `gardenmart`
   - `KEY_PASSWORD`: password kunci

3. Deploy backend terbaru ke AWS. Endpoint `/versi-minimum` sekarang
   juga mengembalikan `versi_terbaru`, `url_unduh`, dan
   `ada_versi_baru`. Backend lama tidak mengirim field itu dan
   aplikasi lama maupun baru tetap jalan, popup saja yang tidak muncul.

## Setiap rilis

1. Merge fitur ke `main` lewat PR seperti biasa.
2. GitHub, tab Actions, workflow **Rilis APK**, Run workflow.
   Isi versi dan build number customer dan seller. Build number
   wajib naik dari rilis sebelumnya.
3. Workflow membuat GitHub Release berisi
   `gardenmart-customer.apk` dan `daclanari-seller.apk`.
4. Umumkan rilis ke aplikasi lewat backend. Login admin lalu:

   ```bash
   curl -X PATCH http://16.16.196.20:8001/admin/versi-minimum \
     -H "Authorization: Bearer TOKEN_ADMIN" \
     -H "Content-Type: application/json" \
     -d '{
       "customer_terbaru": "0.1.1",
       "customer_url": "https://github.com/DarulQutni-Q/groceryMobileAPP/releases/download/rilis-N/gardenmart-customer.apk",
       "seller_terbaru": "1.0.1",
       "seller_url": "https://github.com/DarulQutni-Q/groceryMobileAPP/releases/download/rilis-N/daclanari-seller.apk"
     }'
   ```

   Ganti `rilis-N` dengan tag dari workflow. Aplikasi lama yang
   dibuka setelah ini menampilkan popup update.
5. Kalau update bersifat wajib, sekalian naikkan `customer` dan
   `seller` (versi minimum) pada PATCH yang sama. Di bawah minimum,
   aplikasi menampilkan layar blokir dengan tombol update yang sama.

## Checklist uji sebelum dipakai kelompok

- [ ] APK rilis pertama terpasang manual di satu HP, login bisa,
      data ke-load.
- [ ] Rilis kedua dengan versi dan build number lebih tinggi.
- [ ] Backend diumumkan versi terbaru dan URL rilis kedua.
- [ ] Aplikasi lama dibuka, popup update muncul.
- [ ] Update sekarang, unduhan selesai, installer Android muncul,
      install menimpa berhasil tanpa hapus aplikasi.
- [ ] Setelah update, login dan data lama masih ada, versi di
      aplikasi sudah yang baru, popup tidak muncul lagi.
- [ ] Ulangi untuk seller.
