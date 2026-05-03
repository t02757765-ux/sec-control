# Windows Güvenlik Denetim Betiği (PowerShell)
# Bu betik, Windows sistemdeki temel güvenlik yapılandırmalarını ve potansiyel zafiyetleri raporlar.
# Yönetici yetkisi ile çalıştırılmalıdır.

Write-Host "=== WINDOWS GÜVENLİK DENETİM RAPORU ===" -ForegroundColor Cyan
Write-Host "Tarih: $(Get-Date)"
Write-Host "--------------------------------------"

# 1. Windows Güncelleme Durumu
Write-Host "`n[+] Windows Güncelleme Kontrolü" -ForegroundColor Yellow
try {
    $Session = New-Object -ComObject Microsoft.Update.Session
    $Searcher = $Session.CreateUpdateSearcher()
    $Results = $Searcher.Search("IsInstalled=0")
    
    if ($Results.Updates.Count -gt 0) {
        Write-Host "[!] UYARI: $($Results.Updates.Count) adet bekleyen güncelleme var." -ForegroundColor Red
        foreach ($Update in $Results.Updates) {
            Write-Host "  - $($Update.Title)"
        }
    } else {
        Write-Host "[OK] Sistem güncel görünüyor." -ForegroundColor Green
    }
} catch {
    Write-Host "[!] Hata: Güncelleme durumu kontrol edilemedi. COM nesnesine erişim sorunu olabilir." -ForegroundColor Red
}

# 2. Açık Portlar ve Dinlenen Bağlantılar
Write-Host "`n[+] Ağ ve Açık Port Analizi" -ForegroundColor Yellow
$Connections = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Select-Object LocalPort, OwningProcess
if ($Connections) {
    Write-Host "Dinlenen TCP Portları:"
    foreach ($Conn in $Connections) {
        $ProcessName = (Get-Process -Id $Conn.OwningProcess -ErrorAction SilentlyContinue).ProcessName
        Write-Host "  Port: $($Conn.LocalPort) - Proses: $ProcessName"
    }
} else {
    Write-Host "[OK] Şüpheli dinleme portu bulunamadı veya erişim engellendi." -ForegroundColor Green
}

# 3. Güvenlik Duvarı Durumu
Write-Host "`n[+] Windows Güvenlik Duvarı Durumu" -ForegroundColor Yellow
$Profiles = Get-NetFirewallProfile -ErrorAction SilentlyContinue
foreach ($Profile in $Profiles) {
    $Status = if ($Profile.Enabled) { "Aktif" } else { "Pasif" }
    $Color = if ($Profile.Enabled) { "Green" } else { "Red" }
    Write-Host "  $($Profile.Name) Profili: $Status" -ForegroundColor $Color
    if (-not $Profile.Enabled) {
        Write-Host "[!] UYARI: $($Profile.Name) güvenlik duvarı profili kapalı!" -ForegroundColor Red
    }
}

# 4. Yerel Yönetici Hesapları
Write-Host "`n[+] Yerel Yönetici Grubu Üyeleri" -ForegroundColor Yellow
try {
    $AdminGroup = [ADSI]"WinNT://./Administrators,group"
    $Members = $AdminGroup.psbase.Invoke("Members")
    foreach ($Member in $Members) {
        $Name = $Member.GetType().InvokeMember("Name", 'GetProperty', $null, $Member, $null)
        Write-Host "  - $Name"
    }
} catch {
    Write-Host "[!] Bilgi alınamadı. Betiği Yönetici olarak çalıştırın." -ForegroundColor Red
}

# 5. Antivirüs Durumu (Windows Defender)
Write-Host "`n[+] Antivirüs / Windows Defender Durumu" -ForegroundColor Yellow
try {
    $Status = Get-MpComputerStatus -ErrorAction Stop
    if ($Status.AntivirusEnabled) {
        Write-Host "[OK] Antivirüs koruması aktif." -ForegroundColor Green
    } else {
        Write-Host "[!] UYARI: Antivirüs koruması KAPALI!" -ForegroundColor Red
    }
    
    if ($Status.RealTimeProtectionEnabled) {
        Write-Host "[OK] Gerçek zamanlı koruma aktif." -ForegroundColor Green
    } else {
        Write-Host "[!] UYARI: Gerçek zamanlı koruma KAPALI!" -ForegroundColor Red
    }
} catch {
    Write-Host "[!] Windows Defender durumu kontrol edilemedi. Üçüncü parti antivirüs kullanılıyor olabilir." -ForegroundColor Yellow
}

Write-Host "`n=== DENETİM TAMAMLANDI ===" -ForegroundColor Cyan
