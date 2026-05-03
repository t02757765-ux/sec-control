#!/data/local/tmp/bash
# Android (Termux) Güvenlik Denetim Betiği
# Bu betik, ROOT erişimi olan Android cihazlarda (Termux üzerinden) temel güvenlik kontrollerini yapar.
# NOT: Bazı kontroller ROOT yetkisi gerektirir.

echo "=== ANDROID GÜVENLİK DENETİM RAPORU ==="
echo "Tarih: $(date)"
echo "--------------------------------------"

# 1. ROOT Erişim Kontrolü
echo -e "\n[+] ROOT Erişim Durumu"
if [ "$(id -u)" == "0" ]; then
    echo "[OK] ROOT yetkisi ile çalışılıyor."
else
    echo "[!] UYARI: ROOT yetkisi yok. Bazı denetimler atlanacak veya kısıtlı olacak."
fi

# 2. Android Sürümü ve Yama Seviyesi
echo -e "\n[+] Sistem Bilgisi"
if [ -f /system/build.prop ]; then
    ANDROID_VER=$(getprop ro.build.version.release 2>/dev/null || grep "ro.build.version.release" /system/build.prop | cut -d'=' -f2)
    SECURITY_PATCH=$(getprop ro.build.version.security_patch 2>/dev/null || grep "ro.build.version.security_patch" /system/build.prop | cut -d'=' -f2)
    echo "Android Sürümü: $ANDROID_VER"
    echo "Güvenlik Yaması: $SECURITY_PATCH"
    
    # Basit bir tarih kontrolü (yıl bazında)
    CURRENT_YEAR=$(date +%Y)
    PATCH_YEAR=$(echo $SECURITY_PATCH | cut -d'-' -f1)
    if [ ! -z "$PATCH_YEAR" ] && [ "$PATCH_YEAR" -lt "$((CURRENT_YEAR - 1))" ]; then
        echo "[!] UYARI: Güvenlik yaması eski olabilir."
    else
        echo "[OK] Güvenlik yaması güncel görünüyor."
    fi
else
    echo "[!] build.prop dosyasına erişilemedi."
fi

# 3. ADB Debugging Durumu
echo -e "\n[+] USB Hata Ayıklama (ADB) Durumu"
ADB_STATUS=$(getprop persist.sys.usb.config 2>/dev/null)
if [[ "$ADB_STATUS" == *"adb"* ]]; then
    echo "[!] UYARI: USB Hata Ayıklama (ADB) aktif. Cihaz fiziksel erişime karşı daha savunmasız."
else
    echo "[OK] USB Hata Ayıklama kapalı görünüyor."
fi

# 4. Bilinmeyen Kaynaklar (Basit Kontrol)
echo -e "\n[+] Bilinmeyen Kaynaklardan Yükleme"
# Modern Android sürümlerinde bu ayar uygulama bazındadır, global değildir.
# Ancak genel bir fikir verebilir.
UNKNOWN_SOURCES=$(settings get global install_non_market_apps 2>/dev/null)
if [ "$UNKNOWN_SOURCES" == "1" ]; then
    echo "[!] UYARI: Bilinmeyen kaynaklardan yükleme global olarak açık olabilir."
else
    echo "[OK] Bilinmeyen kaynaklardan yükleme kapalı veya kısıtlı."
fi

# 5. Açık Portlar (Netstat gerektirir)
echo -e "\n[+] Ağ ve Açık Port Analizi"
if command -v netstat &> /dev/null; then
    echo "Dinlenen TCP Portları:"
    netstat -tuln 2>/dev/null | grep LISTEN
elif command -v ss &> /dev/null; then
    echo "Dinlenen TCP Portları:"
    ss -tuln 2>/dev/null | grep LISTEN
else
    echo "[!] netstat veya ss komutu bulunamadı."
fi

# 6. Tehlikeli İzinler (Paket Yöneticisi ile basit kontrol)
echo -e "\n[+] Yüksek Riskli İzinlere Sahip Uygulamalar (Örnek)"
# ROOT gerekli olabilir
if [ "$(id -u)" == "0" ] && command -v pm &> /dev/null; then
    echo "SMS izni olan uygulamalar:"
    pm list permissions -g -d android.permission.SEND_SMS 2>/dev/null | grep package
    echo "Konum izni olan uygulamalar (kısmi):"
    pm list permissions -g -d android.permission.ACCESS_FINE_LOCATION 2>/dev/null | head -n 5
else
    echo "[!] Detaylı izin taraması için ROOT ve 'pm' komutu gereklidir."
fi

# 7. Şifreleme Durumu
echo -e "\n[+] Disk Şifreleme Durumu"
ENCRYPTION=$(getprop ro.crypto.state 2>/dev/null)
if [ "$ENCRYPTION" == "encrypted" ]; then
    echo "[OK] Cihaz şifrelenmiş."
else
    echo "[!] UYARI: Cihaz şifrelenmemiş veya durumu belirsiz."
fi

echo -e "\n=== DENETİM TAMAMLANDI ==="
echo "Not: Android güvenliği için ayrıca 'Play Protect' durumunu ayarlardan kontrol ediniz."
