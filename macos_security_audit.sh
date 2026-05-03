#!/bin/bash
# macOS Güvenlik Denetim Betiği
# Bu betik, macOS sistemdeki temel güvenlik yapılandırmalarını ve potansiyel zafiyetleri raporlar.

echo "=== MACOS GÜVENLİK DENETİM RAPORU ==="
echo "Tarih: $(date)"
echo "--------------------------------------"

# 1. Sistem Güncelleme Durumu
echo -e "\n[+] macOS Güncelleme Kontrolü"
if command -v softwareupdate &> /dev/null; then
    echo "Mevcut güncellemeler taranıyor..."
    UPDATES=$(softwareupdate -l 2>&1 | grep -c "*")
    if [ "$UPDATES" -gt 0 ]; then
        echo "[!] UYARI: $UPDATES adet bekleyen sistem güncellemesi var."
        softwareupdate -l 2>&1 | grep "*"
    else
        echo "[OK] Sistem güncel görünüyor."
    fi
else
    echo "[!] softwareupdate komutu bulunamadı."
fi

# 2. Güvenlik Duvarı Durumu
echo -e "\n[+] Güvenlik Duvarı (Firewall) Durumu"
FW_STATUS=$(defaults read /Library/Preferences/com.apple.alf globalstate 2>/dev/null)
if [ "$FW_STATUS" == "1" ]; then
    echo "[OK] Güvenlik duvarı aktif."
else
    echo "[!] UYARI: Güvenlik duvarı kapalı veya yapılandırılmamış."
fi

# 3. Otomatik Giriş Durumu
echo -e "\n[+] Otomatik Giriş (Auto-Login) Kontrolü"
AUTO_LOGIN=$(defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser 2>/dev/null)
if [ -z "$AUTO_LOGIN" ] || [ "$AUTO_LOGIN" == "(null)" ]; then
    echo "[OK] Otomatik giriş kapalı."
else
    echo "[!] UYARI: Otomatik giriş açık olan kullanıcı: $AUTO_LOGIN"
fi

# 4. Kök Kullanıcı (Root) Durumu
echo -e "\n[+] Root Kullanıcı Durumu"
if dscl . -read /Users/root AuthenticationAuthority 2>/dev/null; then
    echo "[!] UYARI: Root hesabı aktif olabilir. Dikkatli kullanın."
else
    echo "[OK] Root hesabı varsayılan olarak devre dışı görünüyor."
fi

# 5. Açık Portlar
echo -e "\n[+] Ağ ve Açık Port Analizi"
if command -v lsof &> /dev/null; then
    echo "Dinlenen TCP Portları:"
    lsof -iTCP -sTCP:LISTEN -P -n 2>/dev/null | grep LISTEN
elif command -v netstat &> /dev/null; then
    netstat -an | grep LISTEN
else
    echo "[!] Port taraması için gerekli araçlar bulunamadı."
fi

# 6. FileVault Şifreleme Durumu
echo -e "\n[+] Disk Şifreleme (FileVault) Durumu"
FV_STATUS=$(fdesetup status 2>/dev/null)
if [[ "$FV_STATUS" == *"FileVault is On"* ]]; then
    echo "[OK] FileVault şifreleme aktif."
else
    echo "[!] UYARI: FileVault şifreleme kapalı. Verileriniz fiziksel erişime karşı korumasız olabilir."
fi

# 7. Uygulama Güvenliği (Gatekeeper)
echo -e "\n[+] Gatekeeper (Uygulama Kaynağı) Durumu"
GK_STATUS=$(spctl --status 2>/dev/null)
if [ "$GK_STATUS" == "assessments enabled" ]; then
    echo "[OK] Gatekeeper aktif. Sadece güvenilir kaynaklardan uygulama çalıştırılabilir."
else
    echo "[!] UYARI: Gatekeeper kapalı. Bilinmeyen kaynaklı uygulamalar çalıştırılabilir."
fi

echo -e "\n=== DENETİM TAMAMLANDI ==="
