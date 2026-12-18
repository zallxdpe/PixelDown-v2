#!/system/bin/sh
SKIPUNZIP=0

ui_print "- Pixel Downgrader v1.0.0 (v2 repo)"
ui_print "- Perangkat: $ARCH"

if [ "$ZYGISK_ENABLED" != "1" ]; then
  ui_print "  "
  ui_print "  ! PERINGATAN: Zygisk tidak aktif!"
  ui_print "  ! Aktifkan Zygisk di pengaturan Magisk/KernelSU,"
  ui_print "  ! lalu reboot, modul tidak akan jalan."
else
  ui_print "- Zygisk terdeteksi, OK"
fi

# konfigurasi default (jangan timpa config lama saat update)
if [ ! -f "$MODDIR/config.prop" ]; then
  cp -f "$MODDIR/config.prop.default" "$MODDIR/config.prop" 2>/dev/null
  ui_print "- Config default dibuat"
else
  ui_print "- Config lama dipertahankan"
  rm -f "$MODDIR/config.prop.default" 2>/dev/null
fi

chmod 644 "$MODDIR/config.prop" 2>/dev/null
chmod 755 "$MODDIR/service.sh" 2>/dev/null
chmod 755 "$MODDIR/pdwebui-cgi/pd.cgi" 2>/dev/null

ui_print "  "
ui_print "- Install selesai. Reboot untuk aktif."
ui_print "- Buka Magisk/KSU -> Modul -> WebUI"
ui_print "  untuk atur level pixelation & tambah game custom."
ui_print "  "
ui_print "  RISIKO BAN: modul inject proses game."
ui_print "  Gunakan akun cadangan saat menguji."
