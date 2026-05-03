# Çok Platformlu Güvenlik Denetim Araçları

Bu klasör, Windows, Linux, macOS ve Android işletim sistemleri için temel güvenlik açıklarını ve yapılandırma hatalarını tespit etmeye yarayan betikleri içerir.

## ⚠️ Önemli Uyarı
Bu araçlar sadece **kendi sahip olduğunuz sistemlerde** veya **test izniniz olan ortamlarda** kullanılmalıdır. İzinsiz sistem taraması yasa dışıdır.

---

## 1. Linux (`linux_security_audit.sh`)
Linux tabanlı sistemlerde (Ubuntu, Debian, CentOS, vb.) çalışır.

**Kontroller:**
- Paket güncelleme durumu
- Açık portlar ve dinlenen servisler
- Kritik dosya izinleri (`/etc/shadow`, `/etc/passwd`)
- Fail2Ban servisi durumu
- Shell erişimi olan kullanıcılar

**Çalıştırma:**
```bash
sudo bash linux_security_audit.sh
```

---

## 2. Windows (`windows_security_audit.ps1`)
Windows 10/11 sistemlerde PowerShell ile çalışır. Yönetici yetkisi gerektirir.

**Kontroller:**
- Windows Update durumu
- Açık TCP portları ve ilişkili prosesler
- Güvenlik Duvarı (Firewall) profili durumu
- Yerel Yönetici grubu üyeleri
- Windows Defender / Antivirüs durumu

**Çalıştırma:**
PowerShell'i "Yönetici Olarak Çalıştır" ile açıp:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\windows_security_audit.ps1
```

---

## 3. macOS (`macos_security_audit.sh`)
Apple macOS sistemlerde Terminal üzerinden çalışır.

**Kontroller:**
- macOS sistem güncellemeleri
- Güvenlik Duvarı (Firewall) durumu
- Otomatik Giriş (Auto-Login) ayarı
- Root hesap durumu
- FileVault disk şifreleme durumu
- Gatekeeper uygulama güvenliği

**Çalıştırma:**
```bash
chmod +x macos_security_audit.sh
./macos_security_audit.sh
```

---

## 4. Android (`android_security_audit.sh`)
ROOT erişimi olan Android cihazlarda Termux uygulaması üzerinden çalışır.

**Kontroller:**
- ROOT erişim durumu
- Android sürümü ve güvenlik yaması seviyesi
- USB Hata Ayıklama (ADB) durumu
- Bilinmeyen kaynaklardan yükleme ayarı
- Disk şifreleme durumu
- Yüksek riskli izinlere sahip uygulamalar

**Çalıştırma:**
Termux uygulamasını açın ve ROOT erişimi verin:
```bash
su
sh android_security_audit.sh
```

---

## Genel Kullanım Notları
- Bu betikler **pasif denetim** yapar; sisteme zarar vermez veya değişiklik yapmaz.
- Çıktılarda `[OK]` güvenli durumu, `[!] UYARI` ise potansiyel bir zafiyeti gösterir.
- Betikler sürekli geliştirilmeye açık olup, profesyonel penetrasyon testi araçlarının yerine geçmez.
- Daha derinlemesine analiz için `nmap`, `Wireshark`, `Metasploit`, `Burp Suite` gibi araçlar uzmanlar tarafından kullanılmalıdır.

## Lisans
Bu araçlar eğitim ve savunma amaçlı kullanılmak üzere hazırlanmıştır.
