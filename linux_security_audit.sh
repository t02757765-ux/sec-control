# Linux Güvenlik Denetim Aracı
# Sistemdeki güvenlik açıklarını ve yapılandırma sorunlarını tespit eder
#!/bin/bash
echo "=========================================="
echo "Linux Güvenlik Denetim Aracı"
echo "=========================================="
# Renkler
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color
# Root kontrolü
if [ "$EUID" -ne 0 ]; then 
  echo -e "${RED}[HATA]${NC} Bu script root yetkisi ile çalıştırılmalıdır!"
  exit 1
fi
echo -e "${GREEN}[BİLGİ]${NC} Sistem bilgileri toplanıyor..."
# 1. Sistem Güncellemeleri
echo ""
echo "=== Sistem Güncellemeleri ==="
if command -v apt &> /dev/null; then
    update_count=$(apt list --upgradable 2>/dev/null | wc -l)
    update_count=$((update_count - 1))
    if [ "$update_count" -gt 0 ]; then
        echo -e "${RED}[UYARI]${NC} $update_count güncelleme mevcut!"
    else
        echo -e "${GREEN}[İYİ]${NC} Sistem güncel"
    fi
elif command -v yum &> /dev/null; then
    update_count=$(yum check-update 2>/dev/null | wc -l)
    if [ "$update_count" -gt 0 ]; then
        echo -e "${RED}[UYARI]${NC} $update_count güncelleme mevcut!"
    else
        echo -e "${GREEN}[İYİ]${NC} Sistem güncel"
    fi
fi
# 2. Açık Portlar
echo ""
echo "=== Açık Portlar ==="
if command -v ss &> /dev/null; then
    open_ports=$(ss -tuln | grep LISTEN)
    if [ -n "$open_ports" ]; then
        echo -e "${YELLOW}[BİLGİ]${NC} Dinleyen servisler:"
        echo "$open_ports"
    else
        echo -e "${GREEN}[İYİ]${NC} Açık port bulunamadı"
    fi
elif command -v netstat &> /dev/null; then
    open_ports=$(netstat -tuln | grep LISTEN)
    if [ -n "$open_ports" ]; then
        echo -e "${YELLOW}[BİLGİ]${NC} Dinleyen servisler:"
        echo "$open_ports"
    fi
fi
# 3. Kullanıcı Hesapları
echo ""
echo "=== Kullanıcı Hesapları ==="
# UID 0 olan kullanıcılar (root hariç)
root_users=$(awk -F: '($3 == 0) {print $1}' /etc/passwd)
root_count=$(echo "$root_users" | wc -l)
if [ "$root_count" -gt 1 ]; then
    echo -e "${RED}[KRİTİK]${NC} Birden fazla root kullanıcısı var: $root_users"
else
    echo -e "${GREEN}[İYİ]${NC} Tek root kullanıcısı mevcut"
fi
# Boş şifreli hesaplar
empty_pass=$(awk -F: '($2 == "" || $2 == "!") {print $1}' /etc/shadow 2>/dev/null)
if [ -n "$empty_pass" ]; then
    echo -e "${RED}[KRİTİK]${NC} Boş şifreye sahip kullanıcılar: $empty_pass"
else
    echo -e "${GREEN}[İYİ]${NC} Tüm hesaplar şifre korumalı"
fi
# 4. Dosya İzinleri
echo ""
echo "=== Kritik Dosya İzinleri ==="
critical_files="/etc/passwd /etc/shadow /etc/ssh/sshd_config"
for file in $critical_files; do
    if [ -f "$file" ]; then
        perms=$(stat -c "%a" "$file")
        if [ "$file" = "/etc/shadow" ]; then
            if [ "$perms" != "600" ] && [ "$perms" != "400" ]; then
                echo -e "${RED}[UYARI]${NC} $file izinleri çok açık: $perms"
            else
                echo -e "${GREEN}[İYİ]${NC} $file izinleri güvenli: $perms"
            fi
        elif [ "$file" = "/etc/passwd" ]; then
            if [ "$perms" != "644" ]; then
                echo -e "${YELLOW}[UYARI]${NC} $file izinleri beklenenden farklı: $perms"
            else
                echo -e "${GREEN}[İYİ]${NC} $file izinleri doğru: $perms"
            fi
        fi
    fi
done
# 5. SSH Yapılandırması
echo ""
echo "=== SSH Güvenliği ==="
if [ -f /etc/ssh/sshd_config ]; then
    if grep -q "PermitRootLogin yes" /etc/ssh/sshd_config; then
        echo -e "${RED}[UYARI]${NC} SSH root girişi aktif"
    else
        echo -e "${GREEN}[İYİ]${NC} SSH root girişi kapalı"
    fi
    
    if grep -q "PasswordAuthentication yes" /etc/ssh/sshd_config; then
        echo -e "${YELLOW}[UYARI]${NC} SSH şifre kimlik doğrulaması aktif"
    else
        echo -e "${GREEN}[İYİ]${NC} SSH şifre kimlik doğrulaması kapalı"
    fi
else
    echo -e "${YELLOW}[BİLGİ]${NC} SSH sunucusu yüklü değil"
fi
# 6. Firewall Durumu
echo ""
echo "=== Firewall Durumu ==="
if command -v ufw &> /dev/null; then
    if ufw status | grep -q "Status: active"; then
        echo -e "${GREEN}[İYİ]${NC} UFW firewall aktif"
    else
        echo -e "${RED}[UYARI]${NC} UFW firewall pasif"
    fi
elif command -v firewall-cmd &> /dev/null; then
    if firewall-cmd --state | grep -q "running"; then
        echo -e "${GREEN}[İYİ]${NC} Firewalld aktif"
    else
        echo -e "${RED}[UYARI]${NC} Firewalld pasif"
    fi
else
    echo -e "${YELLOW}[BİLGİ]${NC} Firewall aracı bulunamadı"
fi
# 7. Fail2Ban
echo ""
echo "=== Fail2Ban Durumu ==="
if command -v fail2ban-client &> /dev/null; then
    if fail2ban-client status | grep -q "Server"; then
        echo -e "${GREEN}[İYİ]${NC} Fail2Ban çalışıyor"
    else
        echo -e "${RED}[UYARI]${NC} Fail2Ban çalışmıyor"
    fi
else
    echo -e "${YELLOW}[BİLGİ]${NC} Fail2Ban yüklü değil"
fi
echo ""
echo "=========================================="
echo "Denetim Tamamlandı"
echo "=========================================="
