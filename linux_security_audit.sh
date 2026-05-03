#!/bin/bash
# Linux Güvenlik Denetim Betiği
# Bu betik, sistemdeki temel güvenlik yapılandırmalarını ve potansiyel zafiyetleri raporlar.
# Yetki gerektiren işlemler için sudo ile çalıştırılmalıdır.

echo "=== LINUX GÜVENLİK DENETİM RAPORU ==="
echo "Tarih: $(date)"
echo "--------------------------------------"

# 1. Sistem Güncelleme Durumu
echo -e "\n[+] Sistem Güncelleme Kontrolü"
if command -v apt &> /dev/null; then
    apt update -q 2>/dev/null
    UPGRADES=$(apt list --upgradable -q 2>/dev/null | wc -l)
    echo "Mevcut güncellenebilir paket sayısı: $UPGRADES"
    if [ "$UPGRADES" -gt 1 ]; then
        echo "[!] UYARI: Sistem güncel değil. Güvenlik yamaları uygulanmalı."
    else
        echo "[OK] Sistem paketleri güncel görünüyor."
    fi
elif command -v yum &> /dev/null; then
    yum check-update -q
    if [ $? -ne 0 ]; then
        echo "[!] UYARI: Güncellemeler mevcut."
    else
        echo "[OK] Sistem paketleri güncel."
    fi
fi

# 2. Açık Portlar ve Dinlenen Servisler
echo -e "\n[+] Ağ ve Açık Port Analizi"
if command -v ss &> /dev/null; then
    echo "Dinlenen TCP Portları:"
    ss -tulpn | grep LISTEN
elif command -v netstat &> /dev/null; then
    echo "Dinlenen TCP Portları:"
    netstat -tulpn | grep LISTEN
else
    echo "[!] ss veya netstat komutu bulunamadı."
fi

# 3. Kritik Dosya İzinleri (Örnek: /etc/passwd, /etc/shadow)
echo -e "\n[+] Kritik Dosya İzinleri"
for file in /etc/passwd /etc/shadow /etc/ssh/sshd_config; do
    if [ -f "$file" ]; then
        perms=$(stat -c %a "$file" 2>/dev/null)
        echo "$file izinleri: $perms"
        if [ "$file" == "/etc/shadow" ] && [ "$perms" != "640" ] && [ "$perms" != "600" ] && [ "$perms" != "000" ]; then
            echo "[!] KRİTİK: /etc/shadow dosyası çok açık olabilir!"
        fi
    fi
done

# 4. Fail2ban Durumu
echo -e "\n[+] Saldırı Koruma (Fail2Ban) Durumu"
if systemctl is-active --quiet fail2ban; then
    echo "[OK] Fail2Ban servisi çalışıyor."
else
    echo "[!] UYARI: Fail2Ban servisi çalışmıyor. Brute-force saldırılarına karşı korumasız olabilirsiniz."
fi

# 5. Kullanıcı Hesapları ve Shell Erişimi
echo -e "\n[+] Shell Erişimi Olan Kullanıcılar"
grep -E "/bin/(bash|sh|zsh)" /etc/passwd | cut -d: -f1

echo -e "\n=== DENETİM TAMAMLANDI ==="
