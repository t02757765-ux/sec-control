# Linux Güvenlik Denetim Aracı
# Sistemdeki güvenlik açıklarını ve yapılandırma sorunlarını tespit eder
#!/bin/bash
################################################################################
# LINUX GÜVENLİK DENETİM BETİĞİ - GELİŞMİŞ VERSİYON
# Bu betik, sistemdeki güvenlik yapılandırmalarını, kernel parametrelerini,
# dosya izinlerini, ağ güvenliğini ve daha fazlasını detaylıca raporlar.
# Yetki gerektiren işlemler için sudo ile çalıştırılmalıdır.
################################################################################

# Renk Tanımları
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Log dosyası
LOG_FILE="security_audit_$(date +%Y%m%d_%H%M%S).log"

# Fonksiyon: Başlık Yazdırma
print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${WHITE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

# Fonksiyon: Durum Mesajı
print_status() {
    local status=$1
    local message=$2
    case $status in
        "OK")
            echo -e "${GREEN}[✓ OK]${NC} $message"
            ;;
        "WARN")
            echo -e "${YELLOW}[!] UYARI:${NC} $message"
            ;;
        "CRIT")
            echo -e "${RED}[✗ KRİTİK]${NC} $message"
            ;;
        "INFO")
            echo -e "${CYAN}[i] BİLGİ:${NC} $message"
            ;;
        *)
            echo -e "$message"
            ;;
    esac
}

# Ana Başlık
clear
echo -e "${WHITE}╔════════════════════════════════════════════════════╗${NC}"
echo -e "${WHITE}║     LINUX GÜVENLİK DENETİM RAPORU                  ║${NC}"
echo -e "${WHITE}╚════════════════════════════════════════════════════╝${NC}"
echo -e "${CYAN}Tarih: $(date)${NC}"
echo -e "${CYAN}Kullanıcı: $(whoami)${NC}"
echo -e "${CYAN}Sunucu: $(hostname)${NC}"
echo ""

# 1. SİSTEM GÜNCELLEME DURUMU
print_header "📦 SİSTEM GÜNCELLEME KONTROLÜ"
if command -v apt &> /dev/null; then
    apt update -q 2>/dev/null
    UPGRADES=$(apt list --upgradable -q 2>/dev/null | grep -c upgradable)
    echo "Mevcut güncellenebilir paket sayısı: $UPGRADES"
    if [ "$UPGRADES" -gt 0 ]; then
        print_status "WARN" "Sistem güncel değil. $UPGRADES paket güncellenmeli."
        echo -e "${YELLOW}Güncelleme komutu: sudo apt upgrade -y${NC}"
    else
        print_status "OK" "Sistem paketleri güncel görünüyor."
    fi
elif command -v yum &> /dev/null; then
    YUM_UPDATES=$(yum check-update -q 2>/dev/null | wc -l)
    if [ "$YUM_UPDATES" -gt 2 ]; then
        print_status "WARN" "Güncellemeler mevcut."
    else
        print_status "OK" "Sistem paketleri güncel."
    fi
fi

# 2. KERNEL BİLGİSİ VE GÜVENLİK PARAMETRELERİ
print_header "🐧 KERNEL GÜVENLİK PARAMETRELERİ"
KERNEL_VERSION=$(uname -r)
echo -e "${CYAN}Kernel Versiyonu: $KERNEL_VERSION${NC}"

# Sysctl güvenlik parametreleri kontrolü
declare -A SYSCTL_CHECKS=(
    ["net.ipv4.ip_forward"]="0"
    ["net.ipv4.conf.all.send_redirects"]="0"
    ["net.ipv4.conf.default.send_redirects"]="0"
    ["net.ipv4.conf.all.accept_source_route"]="0"
    ["net.ipv4.conf.default.accept_source_route"]="0"
    ["net.ipv4.conf.all.accept_redirects"]="0"
    ["net.ipv4.conf.default.accept_redirects"]="0"
    ["net.ipv4.conf.all.secure_redirects"]="0"
    ["net.ipv4.conf.default.secure_redirects"]="0"
    ["net.ipv4.conf.all.log_martians"]="1"
    ["net.ipv4.conf.default.log_martians"]="1"
    ["net.ipv4.icmp_echo_ignore_broadcasts"]="1"
    ["net.ipv4.icmp_ignore_bogus_error_responses"]="1"
    ["net.ipv4.conf.all.rp_filter"]="1"
    ["net.ipv4.conf.default.rp_filter"]="1"
    ["net.ipv4.tcp_syncookies"]="1"
)

CRITICAL_ISSUES=0
for param in "${!SYSCTL_CHECKS[@]}"; do
    expected=${SYSCTL_CHECKS[$param]}
    actual=$(sysctl -n $param 2>/dev/null || echo "N/A")
    if [ "$actual" == "$expected" ]; then
        print_status "OK" "$param = $actual"
    elif [ "$actual" == "N/A" ]; then
        print_status "INFO" "$param desteklenmiyor veya bulunamadı"
    else
        print_status "WARN" "$param = $actual (Beklenen: $expected)"
        ((CRITICAL_ISSUES++))
    fi
done

if [ $CRITICAL_ISSUES -gt 5 ]; then
    print_status "CRIT" "Kernel güvenlik parametrelerinde ciddi sorunlar var!"
fi

# 3. KERNEL MODÜL GÜVENLİĞİ
print_header "📋 KERNEL MODÜL GÜVENLİĞİ"
DANGEROUS_MODULES=("dccp" "sctp" "rds" "tipc" "bluetooth" "usb-storage" "firewire-core")
LOADED_MODULES=$(lsmod 2>/dev/null)

for mod in "${DANGEROUS_MODULES[@]}"; do
    if echo "$LOADED_MODULES" | grep -q "^$mod"; then
        print_status "WARN" "Potansiyel riskli modül yüklü: $mod"
    else
        print_status "OK" "Modül yüklü değil: $mod"
    fi
done

# 4. KRİTİK DOSYA İZİNLERİ
print_header "📁 KRİTİK DOSYA İZİNLERİ"
CRITICAL_FILES=(
    "/etc/passwd:644"
    "/etc/shadow:600"
    "/etc/group:644"
    "/etc/gshadow:640"
    "/etc/ssh/sshd_config:600"
    "/etc/hosts:644"
    "/etc/hosts.allow:644"
    "/etc/hosts.deny:644"
    "/etc/crontab:600"
)

for item in "${CRITICAL_FILES[@]}"; do
    file=$(echo $item | cut -d: -f1)
    expected_perm=$(echo $item | cut -d: -f2)
    if [ -f "$file" ]; then
        actual_perm=$(stat -c %a "$file" 2>/dev/null)
        if [ "$actual_perm" == "$expected_perm" ] || [ "$file" == "/etc/shadow" ] && [ "$actual_perm" -le 640 ]; then
            print_status "OK" "$file izinleri: $actual_perm"
        else
            print_status "WARN" "$file izinleri: $actual_perm (Beklenen: $expected_perm)"
        fi
    else
        print_status "INFO" "$file bulunamadı"
    fi
done

# SUID/SGID dosyaları taraması
print_header "⚠️ SUID/SGID DOSYA TARAMASI"
SUID_COUNT=$(find / -perm -4000 -type f 2>/dev/null | wc -l)
SGID_COUNT=$(find / -perm -2000 -type f 2>/dev/null | wc -l)
echo -e "${CYAN}Toplam SUID dosya sayısı: $SUID_COUNT${NC}"
echo -e "${CYAN}Toplam SGID dosya sayısı: $SGID_COUNT${NC}"

if [ "$SUID_COUNT" -gt 50 ]; then
    print_status "WARN" "Çok sayıda SUID dosya tespit edildi. Potansiyel risk!"
fi

echo -e "\n${YELLOW}Şüpheli SUID dosyalar (ilk 10):${NC}"
find / -perm -4000 -type f 2>/dev/null | head -10

# 5. KULLANICI HESAPLARI DENETİMİ
print_header "👥 KULLANICI HESAPLARI DENETİMİ"

# UID 0 olan kullanıcılar (root yetkisi)
print_status "INFO" "UID 0 olan kullanıcılar (root yetkisi):"
awk -F: '($3 == 0) {print $1}' /etc/passwd

# Shell erişimi olan kullanıcılar
print_status "INFO" "Shell erişimi olan kullanıcılar:"
grep -E "/bin/(bash|sh|zsh|fish)" /etc/passwd | cut -d: -f1

# Kilitsiz hesaplar
print_status "INFO" "Şifresiz/kilitsiz hesaplar:"
awk -F: '($2 == "" || $2 == "!") {print $1}' /etc/shadow 2>/dev/null

# Son giriş yapan kullanıcılar
if command -v last &> /dev/null; then
    print_status "INFO" "Son girişler:"
    last -n 5 2>/dev/null | head -6
fi

# 6. AĞ GÜVENLİĞİ
print_header "🌐 AĞ GÜVENLİĞİ VE PORT ANALİZİ"

if command -v ss &> /dev/null; then
    echo -e "${CYAN}Dinlenen TCP Portları:${NC}"
    ss -tulpn 2>/dev/null | grep LISTEN
    OPEN_PORTS=$(ss -tulpn 2>/dev/null | grep -c LISTEN)
    print_status "INFO" "Toplam açık port sayısı: $OPEN_PORTS"
elif command -v netstat &> /dev/null; then
    echo -e "${CYAN}Dinlenen TCP Portları:${NC}"
    netstat -tulpn 2>/dev/null | grep LISTEN
else
    print_status "WARN" "ss veya netstat komutu bulunamadı."
fi

# IPv6 durumu
IPV6_STATUS=$(sysctl -n net.ipv6.conf.all.disable_ipv6 2>/dev/null)
if [ "$IPV6_STATUS" == "1" ]; then
    print_status "OK" "IPv6 devre dışı"
else
    print_status "INFO" "IPv6 aktif"
fi

# 7. FIREWALL DURUMU
print_header "🔥 GÜVENLIK DUVARI (FIREWALL) DURUMU"

if command -v ufw &> /dev/null; then
    UFW_STATUS=$(ufw status 2>/dev/null | head -1)
    if echo "$UFW_STATUS" | grep -q "active"; then
        print_status "OK" "UFW firewall aktif"
        ufw status 2>/dev/null | tail -n +2
    else
        print_status "WARN" "UFW firewall aktif değil"
    fi
fi

if command -v iptables &> /dev/null; then
    IPTABLES_RULES=$(iptables -L -n 2>/dev/null | wc -l)
    if [ "$IPTABLES_RULES" -gt 3 ]; then
        print_status "OK" "iptables kuralları mevcut ($IPTABLES_RULES satır)"
    else
        print_status "WARN" "iptables kuralları yetersiz olabilir"
    fi
fi

# 8. SSH GÜVENLİĞİ
print_header "🔐 SSH GÜVENLİK YAPILANDIRMASI"
SSH_CONFIG="/etc/ssh/sshd_config"
if [ -f "$SSH_CONFIG" ]; then
    # Root login kontrolü
    if grep -q "^PermitRootLogin yes" $SSH_CONFIG; then
        print_status "CRIT" "SSH root girişi AÇIK! PermitRootLogin no yapılmalı."
    else
        print_status "OK" "SSH root girişi kapalı veya kısıtlı"
    fi
    
    # Password authentication
    if grep -q "^PasswordAuthentication yes" $SSH_CONFIG; then
        print_status "WARN" "SSH şifre ile giriş aktif. Key-based auth önerilir."
    else
        print_status "OK" "SSH şifre ile giriş kapalı"
    fi
    
    # Port kontrolü
    SSH_PORT=$(grep "^Port " $SSH_CONFIG | awk '{print $2}')
    if [ -z "$SSH_PORT" ] || [ "$SSH_PORT" == "22" ]; then
        print_status "INFO" "SSH varsayılan port 22 kullanıyor"
    else
        print_status "OK" "SSH özel port kullanıyor: $SSH_PORT"
    fi
else
    print_status "INFO" "SSH sunucu yapılandırması bulunamadı"
fi

# 9. HİZMETLER VE SÜREÇLER
print_header "⚙️ ÇALIŞAN HİZMETLER VE SÜREÇLER"

if command -v systemctl &> /dev/null; then
    FAILED_SERVICES=$(systemctl --failed --no-legend 2>/dev/null | wc -l)
    if [ "$FAILED_SERVICES" -gt 0 ]; then
        print_status "WARN" "$FAILED_SERVICES başarısız hizmet var"
        systemctl --failed --no-legend 2>/dev/null | head -5
    else
        print_status "OK" "Başarısız hizmet yok"
    fi
fi

# Şüpheli süreçler (basit kontrol)
print_status "INFO" "Yüksek kaynak tüketen süreçler (CPU):"
ps aux --sort=-%cpu 2>/dev/null | head -6

# 10. LOG DENETİMİ
print_header "📊 LOG DOSYALARI VE GÜVENLİK OLAYLARI"

AUTH_LOG="/var/log/auth.log"
SECURE_LOG="/var/log/secure"

if [ -f "$AUTH_LOG" ]; then
    FAILED_LOGINS=$(grep -c "Failed password" $AUTH_LOG 2>/dev/null || echo 0)
    print_status "INFO" "Başarısız giriş denemesi sayısı: $FAILED_LOGINS"
    if [ "$FAILED_LOGINS" -gt 10 ]; then
        print_status "WARN" "Yüksek sayıda başarısız giriş tespit edildi!"
    fi
elif [ -f "$SECURE_LOG" ]; then
    FAILED_LOGINS=$(grep -c "Failed password" $SECURE_LOG 2>/dev/null || echo 0)
    print_status "INFO" "Başarısız giriş denemesi sayısı: $FAILED_LOGINS"
fi

# Disk doluluk kontrolü
print_header "💾 DOLULUK VE PARTITION DURUMU"
df -h 2>/dev/null | grep -E "^/dev"
DISK_FULL=$(df -h 2>/dev/null | awk 'NR>1 {print $5}' | grep -o '[0-9]*' | sort -rn | head -1)
if [ "$DISK_FULL" -gt 90 ]; then
    print_status "CRIT" "Disk doluluk oranı kritik: %$DISK_FULL"
elif [ "$DISK_FULL" -gt 80 ]; then
    print_status "WARN" "Disk doluluk oranı yüksek: %$DISK_FULL"
else
    print_status "OK" "Disk doluluk oranı normal: %$DISK_FULL"
fi

# 11. SELINUX / APPARMOR
print_header "🛡️ ZORUNLU ERİŞİM KONTROLÜ (SELinux/AppArmor)"

if command -v getenforce &> /dev/null; then
    SELINUX_STATUS=$(getenforce 2>/dev/null)
    if [ "$SELINUX_STATUS" == "Enforcing" ]; then
        print_status "OK" "SELinux Enforcing modunda"
    elif [ "$SELINUX_STATUS" == "Permissive" ]; then
        print_status "WARN" "SELinux Permissive modunda (tam koruma yok)"
    else
        print_status "INFO" "SELinux durumu: $SELINUX_STATUS"
    fi
fi

if command -v aa-status &> /dev/null; then
    print_status "INFO" "AppArmor durumu:"
    aa-status 2>/dev/null | head -5
fi

# SONUÇ RAPORU
print_header "📝 DENETİM SONUÇ ÖZETİ"
echo -e "${WHITE}Denetim tamamlandı.${NC}"
echo -e "${CYAN}Log dosyası: $LOG_FILE${NC}"
echo ""
echo -e "${YELLOW}ÖNERİLER:${NC}"
echo "1. Tüm güvenlik uyarılarını inceleyin ve gerekli düzeltmeleri yapın."
echo "2. Kernel parametrelerini /etc/sysctl.conf dosyasından kalıcı hale getirin."
echo "3. Düzenli olarak bu denetimi tekrarlayın."
echo "4. Güvenlik duvarı ve IDS/IPS çözümlerini aktif tutun."
echo ""
echo -e "${GREEN}═══════════════════════════════════════════${NC}"
echo -e "${GREEN}   GÜVENLİK DENETİMİ TAMAMLANDI${NC}"
echo -e "${GREEN}═══════════════════════════════════════════${NC}"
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
