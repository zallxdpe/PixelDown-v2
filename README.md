# Pixel Downgrader v2

Modul Magisk/Zygisk untuk menurunkan kualitas visual game Android (efek "grafik jadul"): hook GLES, bukan sekadar mengecilkan resolusi layar.

**Lanjutan dari [zallxdpe/PixelDown](https://github.com/zallxdpe/PixelDown) (v1.0.1, penulis sama).** Repo ini dibuat ulang dengan revisi besar.

## Fitur

- **Mode Filter**: paksa texture filter `GL_LINEAR` → `GL_NEAREST`. Ringan, aman, tampilan jadi burik.
- **Mode Texture**: + downscale tekstur saat upload (`glTexImage2D`/`glTexSubImage2D`). Pixel lebih kuat, tapi lebih agresif.
- **WebUI offline** (dibuka dari menu modul di Magisk/KernelSU):
  - Preset game: **PUBG Mobile** (`com.tencent.igfit`), **Free Fire** (`com.dts.freefireth`), **Mobile Legends: Bang Bang** (`com.mobile.legends`)
  - **Tambah game custom apa pun** (input package name + tombol tambah/hapus)
  - Toggle master + per game, mode, level pixelation 1–5
- **Akses root WebUI berlapis**: API `ksu.exec` / `magisk.exec` / WebUIX → fallback helper daemon root (`busybox httpd` di `127.0.0.1:8083`, dijalankan `service.sh`) → panel manual. Berfungsi di Magisk murni maupun KernelSU.
- Config disimpan di `/data/adb/modules/pixel_down/config.prop` dan diverifikasi tulis-baca setelah simpan.

## Instal

1. Aktifkan **Zygisk** di pengaturan Magisk/KernelSU, reboot.
2. Flash `PixelDown-v1.0.0.zip` via Magisk/KSU.
3. Reboot.
4. Buka **Magisk → Modul → Pixel Downgrader → WebUI**, atur level, tambah game custom jika perlu, tekan **Simpan**.
5. Restart game yang dipilih.

## Peringatan (BACA!)

Modul ini **menyuntik kode ke proses game**. Ada risiko terdeteksi anti-cheat dan **banned**:

- PUBG Mobile: anti-cheat ACE
- Free Fire: anti-cheat bawaan Garena
- Mobile Legends: anti-cheat bawaan Moonton

**Gunakan akun cadangan, bukan akun utama.** Risiko di tanggung pengguna. Resiko makin besar di mode Texture karena modul makin aktif mengubah data yang dikirim ke GPU.

## Format config.prop

```properties
enabled=1
com.tencent.igfit=1
com.tencent.igfit.level=2
com.tencent.igfit.mode=filter
com.mygame.android=1
com.mygame.android.level=3
com.mygame.android.mode=texture
```

- `enabled`: master switch.
- `<pkg>=0|1`: paket apa pun bisa didaftarkan (preset atau custom), proses game yang cocok akan di-hook.
- `<pkg>.mode`: `filter` atau `texture`.
- `<pkg>.level`: 1–5.

## Build dari source

```bash
git clone https://github.com/zallxdpe/PixelDown-v2
cd PixelDown-v2
NDK_DIR=/path/to/android-ndk-r27c ./scripts/build.sh   # build .so arm32+arm64 + paket zip
./scripts/test.sh                                      # unit test JS + test parser native
```

Hasil: `dist/PixelDown-v1.0.0.zip` siap flash. Release di tag `v1.0.0` sudah menyertakan zip.

## Struktur

```
jni/            Zygisk module (C++): hook GOT/PLT GLES, parser config
webroot/        WebUI (HTML/JS, offline)
pdwebui-cgi/    Helper root untuk WebUI (busybox httpd CGI)
service.sh      Boot: jalankan helper WebUI
test/           Unit test (Node.js + C++ host)
docs/DEVELOPER.md   Briefing arsitektur untuk developer
```

## Lisensi & atribusi

GPL-3.0. Lanjutan dari PixelDown oleh zallxdpe (penulis sama). `jni/zygisk.hpp` dari [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk) (GPL-3.0).
