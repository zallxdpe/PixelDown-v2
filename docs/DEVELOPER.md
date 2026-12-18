# Briefing Developer - Pixel Downgrader v2

Dokumen ini untuk developer yang mau lanjut mengembangkan modul. Baca berurutan: alur data, komponen, lalu cara extend.

## 1. Gambaran besar

```
config.prop (root-only file)
        |
        | dibaca companion (proses root zygisk daemon)
        v
Zygisk module (libpixel_down.so)
  preAppSpecialize: tanya companion "apakah <pkg> target?"
  postAppSpecialize: spawn hookThread -> patch GOT/PLT game
        |
        | intercept
        v
Fungsi GLES game (glTexParameteri*, glTexImage2D, glTexSubImage2D)
        |
        v
GPU menggambar lebih burik (filter NEAREST / tekstur diperkecil)
```

WebUI (HTML di `webroot/`) tidak pernah menyentuh proses game. Ia hanya menulis `config.prop` lewat salah satu jalur root (lihat bagian 4). Perubahan berlaku setelah game di-restart karena config dibaca sekali saat proses game dibuat.

## 2. Komponen

### 2.1 `jni/module.cpp` - Zygisk module

- `REGISTER_ZYGISK_MODULE(PixelDown)` + `REGISTER_ZYGISK_COMPANION(companionHandler)` (makro dari `zygisk.hpp`).
- `preAppSpecialize`: dipanggil untuk **setiap** app yang start. Modul mengirim `nice_name` (nama paket) ke companion via socket (`Api::connectCompanion`). Companion menjawab `target=0|1`, `level`, `mode`. Kalau `target=1`, config disimpan ke `g_cfg` dan `g_active=true`.
- `postAppSpecialize`: kalau aktif, spawn `hookThread`. Game biasanya load `libGLESv2.so` setelah specialize, jadi thread ini:
  1. `resolveRealFunctions()` - `dlsym` alamat asli fungsi GLES dari `libGLESv2.so`/`libGLESv1_CM.so`.
  2. `dl_iterate_phdr` + `patchGOT()` - jalan ke tabel dinamis setiap library yang ke-load di proses game, cari relocation `JUMP_SLOT`/`GLOB_DAT` yang menunjuk ke simbol GLES yang di-hook, ganti entry GOT dengan alamat hook. Ini hook level dynamic-linker (bukan inline patch), relatif aman dari crash.
- Hook yang dipasang (lihat `g_hooks[]`): `glTexParameteri`, `glTexParameterf`, `glTexParameteriv`, `glTexParameterfv`, `glTexParameterx`, `glTexParameterxv`, `glTexImage2D`, `glTexSubImage2D`.
- Mode **filter**: hanya remap param filter LINEAR* → NEAREST* di hook `glTexParameter*`.
- Mode **texture**: di `glTexImage2D`/`glTexSubImage2D`, kalau format RGBA/RGB + UNSIGNED_BYTE, data di-downsample box-filter dengan faktor `level+1` (level 1 = bagi 2, level 5 = bagi 6), lalu real call dipanggil dengan dimensi kecil.

### 2.2 `jni/config.h` - parser config (header-only, dipakai companion & test host)

`pdConfigLookup(text, pkg, &GameConfig)` membaca teks config baris `key=value`:
- `enabled=1` (master), `<pkg>=1` (toggle per paket), `<pkg>.mode=filter|texture`, `<pkg>.level=1..5`.
- Pencocokan key **persis** (bukan prefix), jadi `com.foo` tidak pernah ke-match `com.foo.level`.
- Tidak ada daftar paket hardcoded. **Paket apa pun** yang punya baris `<pkg>=1` jadi target. Ini yang memungkinkan game custom dari WebUI.
- Catatan bug v1.0.1: mode dulu di-`atoi` ("texture" → 0, jadi mode texture tidak pernah aktif). Sekarang `pdParseMode` menerima `texture`/`1`.

### 2.3 `webroot/` - WebUI

- `app.js`: logika murni (tanpa DOM), diekspor untuk Node test. Berisi normalisasi callback exec, parser config, builder config, validator, dan `isValidNewPkg`.
- `index.html`: UI. Kartu preset dari `PDCore.PRESETS`, kartu custom dibangun dinamis. Menambah game = push `{pkg, on, mode, level, preset:false}` ke `state.pkgs`, hapus = filter + re-render. Simpan = `buildConfigLines(state)` → `validateConfigLines` → jalur root → baca-ulang → bandingkan.

### 2.4 `pdwebui-cgi/pd.cgi` + `service.sh` - helper root

Masalah yang diselesaikan: aplikasi manager **Magisk murni tidak expose API exec** ke WebUI (KernelSU expose `window.ksu.exec`). Solusi: `service.sh` (dijalankan root saat boot) men-start `busybox httpd` yang **bind ke 127.0.0.1:8083** dan menjadikan `pdwebui-cgi` sebagai docroot. WebUI fetch `http://127.0.0.1:8083/pd.cgi?action=...` (CORS `*`, POST `text/plain` supaya tidak preflight). CGI jalan sebagai root.

Endpoint:
- `ping` → `{"errno":0,"stdout":"pong"}` (dipakai WebUI untuk deteksi).
- `get` → isi `config.prop` (fallback `config.prop.default`).
- `set` → body POST = teks config baru. Setiap baris divalidasi (whitelist karakter `[A-Za-z0-9._#=-]`, wajib `=`, max 200 baris), ditulis ke `config.prop.tmp.$$` lalu `mv` atomik. Baris invalid → ditolak, config lama utuh.

Catatan penting: `json_escape` di pd.cgi harus meng-escape backslash, kutip, newline, dan karakter kontrol, kalau tidak JSON-nya invalid (bug yang pernah ada di iterasi internal).

### 2.5 Urutan jalur root yang dicoba WebUI (`detectExecutors`)

1. `window.ksu.exec` (KernelSU/APatch/WebUIX-compat) - callback `(errno, stdout, stderr)`
2. `window.magisk.exec` - callback, bentuk bisa berbeda
3. `window.$.exec` (WebUIX) - Promise
4. helper daemon (`127.0.0.1:8083`) - deteksi via `ping`
5. panel manual (textarea config + perintah terminal root)

Semua balikan callback dilewatkan `PDCore.normalizeExecArgs` yang menerima bentuk `(errno,stdout,stderr)`, JSON string, `(stdout,stderr)`, atau objek. Kalau tidak ada errno numerik: sukses hanya jika ada stdout, error jika hanya stderr, error juga kalau host tidak mengirim apa pun (dulu jadi sumber "Gagal simpan: undefined").

Simpan via exec = `PDCore.saveCmdText` (printf satu-arg-per-baris + chmod 644), dicoba langsung lalu dibungkus `su -c`. Simpan via daemon = POST body (tidak perlu shell). Setelah simpan selalu **baca-ulang dan bandingkan**.

## 3. Build

- NDK r27c, `ndk-build`, `APP_ABI := armeabi-v7a arm64-v8a`, `APP_PLATFORM := android-26` (`scripts/build.sh`).
- Output `.so` disalin ke `build/module/lib/<abi>/`, dipoles jadi zip dengan `module.prop customize.sh service.sh config.prop.default webroot/ pdwebui-cgi/`.
- Test: `scripts/test.sh` (Node + C++ host parser). CI (`.github/workflows/ci.yml`) menjalankan test + build + packaging per push.

## 4. Cara extend

**Tambah preset game**: tambahkan `{pkg, name}` di `PDCore.PRESETS` (`webroot/app.js`) dan 3 baris di `config.prop.default`. Tidak perlu ubah native sama sekali.

**Tambah hook GLES baru** (misal `glTexImage3D` atau GLES3): deklarasikan typedef + `real_*` + fungsi hook, tambahkan di `g_hooks[]`, tambahkan simbol di test. Hook engine otomatis mempatch semua library yang memuat simbol itu.

**Ganti mekanisme visual** (misal render scale): tempat yang sama (`postAppSpecialize` → hookThread). Ingat: proses game dibaca-saja bagi kita sebaiknya tetap; jangan tulis file apa pun dari proses game (anti-cheat memantau fd aneh).

**Port ke KernelSU module WebUI lain**: WebUI sudah agnostik (ksu.exec didukung). Kalau mau dukung APatch, jalur `window.ksu` biasanya sudah dipakai APatch juga.

## 5. Keamanan yang perlu dijaga

- Jangan longgarkan whitelist karakter di `pd.cgi` dan `validateConfigLines` - itu satu-satunya gerbang menulis config.
- `httpd` harus tetap bind `127.0.0.1`; buka ke LAN berarti perintah root diekspos ke jaringan.
- Config jangan pernah dieksekusi sebagai shell. Parser native membaca `key=value` murni.

## 6. Yang belum bisa diverifikasi otomatis

Efek visual di game asli (PUBG/FF/ML) butuh device + akun uji. Verifikasi yang bisa dilakukan tanpa device: build, struktur zip, parser, validator, CGI roundtrip, simbol ekspor .so. Lanjutkan pengujian on-device seperti di README (section Instal) dengan akun cadangan.
