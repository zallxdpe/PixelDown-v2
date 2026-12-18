#!/system/bin/sh
# Pixel Downgrader v2 - service.sh
# Dipanggil Magisk/KernelSU saat boot (late_start service mode).
# Tugas: pastikan config terbaca + jalankan helper daemon WebUI
# (busybox httpd bind 127.0.0.1:8083) supaya WebUI bisa simpan config
# walau aplikasi manager (Magisk murni) tidak expose API exec.

MODDIR=${0%/*}
chmod 644 "$MODDIR/config.prop" 2>/dev/null
chmod 755 "$MODDIR/pdwebui-cgi/pd.cgi" 2>/dev/null

echo "$(date) PixelDown service started" >> "$MODDIR/boot.log"

# matikan helper lama (kalau ada dari boot sebelumnya / update modul)
pkill -f "pdwebui-cgi" 2>/dev/null
sleep 1

# cari busybox dari manager mana pun
BB=""
for c in /data/adb/magisk/busybox /data/adb/ksu/bin/busybox \
         /data/adb/ap/bin/busybox /data/adb/busybox busybox; do
  if [ -x "$c" ] || command -v "$c" >/dev/null 2>&1; then BB="$c"; break; fi
done

if [ -z "$BB" ]; then
  echo "$(date) busybox tidak ditemukan, helper WebUI tidak jalan" >> "$MODDIR/boot.log"
  exit 0
fi

"$BB" httpd -f -p 127.0.0.1:8083 -h "$MODDIR/pdwebui-cgi" >/dev/null 2>&1 &
echo "$(date) helper WebUI start (busybox=$BB)" >> "$MODDIR/boot.log"
exit 0
