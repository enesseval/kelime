# Bilgisayar kontrolu: yalniz OKUR. Silmez, ayar degistirmez, internete bir sey gondermez.
# Sifre, cerez ya da belge icerigi okumaz. Rapor: bu klasordeki "raporlar".
$ErrorActionPreference = 'SilentlyContinue'
$dir = Join-Path $PSScriptRoot 'raporlar'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm'
$R = New-Object 'System.Collections.Generic.List[string]'   # rapor
$U = New-Object 'System.Collections.Generic.List[string]'   # uyarilar
$N = New-Object 'System.Collections.Generic.List[string]'   # onceki raporla karsilastirilanlar
$cache = @{}
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$araclar = '^(msbuild|wscript|cscript|mshta|regsvr32|rundll32|powershell|pwsh|installutil|regasm|regsvcs|certutil|bitsadmin)$'

function Baslik($t) { $R.Add(''); $R.Add("== $t"); Write-Host "- $t" }
function Kisa($t, $n = 170) { $s = ([string]$t) -replace '\s+', ' '; if ($s.Length -gt $n) { $s.Substring(0, $n) + '...' } else { $s } }
function Imza($p) {
  if (-not $p) { return 'yol okunamadi' }
  if ($cache.ContainsKey($p)) { return $cache[$p] }
  if (-not (Test-Path -LiteralPath $p)) { $v = 'dosya yok' }
  else {
    $s = Get-AuthenticodeSignature -LiteralPath $p
    if ($s.Status -eq 'Valid') { $v = 'imzali: ' + (($s.SignerCertificate.Subject -split ',')[0] -replace '^CN=', '') }
    elseif ($s.Status -eq 'HashMismatch') { $v = 'IMZA BOZUK' }
    elseif ($p -like "$env:ProgramFiles\WindowsApps\*") { $v = 'paketli magaza uygulamasi' }
    else { $v = 'IMZASIZ' }
  }
  $cache[$p] = $v; $v
}
function ExeYolu($c) {
  $c = [Environment]::ExpandEnvironmentVariables([string]$c).Trim()
  if ($c -match '^"([^"]+)"') { return $matches[1] }
  if ($c -match '^(.+?\.(exe|com|bat|cmd|vbs|js|wsf|ps1|scr|dll))(\s|$)') { return $matches[1] }
  $c
}
function Supheli($komut, $imza) {
  $ad = [IO.Path]::GetFileNameWithoutExtension((ExeYolu $komut))
  # rundll32 imzali bir dll calistiriyorsa supheli sayma
  if ($ad -eq 'rundll32' -and $komut -match '\s"?([A-Za-z]:\\[^",]+\.dll)') { return (Imza $matches[1]) -cmatch 'IMZA|dosya yok' }
  ($imza -cmatch 'IMZA') -or ($ad -match $araclar) -or ($komut -match '\.(wsf|vbs|hta|jse)\b') -or ($komut -match '\\Temp\\')
}

Write-Host 'Kontrol basladi, 2-4 dakika surer. Pencereyi kapatma.'
$os = Get-CimInstance Win32_OperatingSystem
$R.Add("Zaman: $(Get-Date -Format 'dd.MM.yyyy HH:mm') | Acilis: $($os.LastBootUpTime.ToString('dd.MM HH:mm')) | Windows kurulumu: $($os.InstallDate.ToString('dd.MM.yyyy')) | Yonetici: $admin")
if (-not $admin) { $U.Add('Yonetici izni verilmedi, rapor EKSIK.') }

Baslik 'DEFENDER'
$av = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct)
$acik = @($av | Where-Object { $_.productState -band 0x1000 })
foreach ($x in $av) { $R.Add("Antivirus: $($x.displayName) | $(if ($x.productState -band 0x1000) { 'ACIK' } else { 'kapali' })") }
if ($av.Count -and -not $acik.Count) { $U.Add('Hicbir antivirus acik gorunmuyor.') }
$baska = @($acik | Where-Object { $_.displayName -notmatch 'Defender' })
$d = Get-MpComputerStatus
if ($d -and $d.AMRunningMode -ne 'Not running' -and $d.AntivirusEnabled) {
  $R.Add("Defender ($($d.AMRunningMode)) gercek zamanli: $($d.RealTimeProtectionEnabled) | Kurcalama korumasi: $($d.IsTamperProtected) | Imza tarihi: $($d.AntivirusSignatureLastUpdated) | Son hizli: $($d.QuickScanEndTime) | Son tam: $($d.FullScanEndTime)")
  if (-not $d.RealTimeProtectionEnabled -and -not $baska.Count) { $U.Add('Defender gercek zamanli koruma KAPALI.') }
  if (-not $d.IsTamperProtected) { $U.Add('Defender kurcalama korumasi kapali.') }
  if (-not $d.FullScanEndTime -or $d.FullScanEndTime -lt (Get-Date).AddDays(-14)) { $U.Add('Defender son 14 gunde tam tarama yapmamis.') }
} elseif ($baska.Count) { $R.Add("Defender devre disi, koruma: $($baska.displayName -join ', '). Tarama sonucuna o programdan bak.") }
else { $U.Add('Defender calismiyor ve baska acik antivirus yok.') }
if ($admin) {
  $m = Get-MpPreference
  foreach ($x in @($m.ExclusionPath) + @($m.ExclusionProcess) + @($m.ExclusionExtension)) { if ($x) { $R.Add("Taranmayan: $x"); $N.Add("Defender dislamasi: $x"); $U.Add("Defender burayi taramiyor: $x") } }
}
$ev = Get-WinEvent -FilterHashtable @{LogName = 'Microsoft-Windows-Windows Defender/Operational'; Id = 1006, 1015, 1116, 1117, 1118, 1119, 5001, 5007, 5010, 5012, 5013; StartTime = (Get-Date).AddDays(-7) } |
  Where-Object { $_.Id -ne 5007 -or $_.Message -match 'Exclusions' } | Select-Object -First 25
foreach ($e in $ev) { $R.Add("$($e.TimeCreated.ToString('dd.MM HH:mm')) olay $($e.Id): $(Kisa $e.Message 260)") }
if ($ev | Where-Object { $_.Id -in 1006, 1015, 1116, 5001, 5010, 5012 }) { $U.Add('Son 7 gunde Defender virus buldu ya da koruma kapatildi, DEFENDER bolumune bak.') }

Baslik 'INTERNETE BAGLANANLAR (60 saniye izlendi)'
$ag1 = Get-NetAdapterStatistics | Measure-Object SentBytes, ReceivedBytes -Sum
$dns = @{}; $gor = @{}
for ($i = 0; $i -lt 12; $i++) {
  Get-DnsClientCache | Where-Object Data | ForEach-Object { $dns[[string]$_.Data] = $_.Entry }
  Get-NetTCPConnection -State Established, SynSent | Where-Object { $_.OwningProcess -ne $PID -and $_.RemoteAddress -notmatch '^(127\.|::1$|0\.0\.0\.0)' } | ForEach-Object {
    $p = Get-Process -Id $_.OwningProcess
    $k = "$($p.ProcessName)|$($p.Path)|$($_.RemoteAddress)|$($_.RemotePort)"
    $gor[$k] = 1 + [int]$gor[$k]
  }
  Start-Sleep -Seconds 5
}
$ag2 = Get-NetAdapterStatistics | Measure-Object SentBytes, ReceivedBytes -Sum
$R.Add(('Acilistan beri giden {0:N0} MB, gelen {1:N0} MB | bu 60 saniyede giden {2:N2} MB, gelen {3:N2} MB' -f ($ag2[0].Sum / 1MB), ($ag2[1].Sum / 1MB), (($ag2[0].Sum - $ag1[0].Sum) / 1MB), (($ag2[1].Sum - $ag1[1].Sum) / 1MB)))
$gor.Keys | Group-Object { ($_ -split '\|')[0..1] -join '|' } | Sort-Object Name | ForEach-Object {
  $ad, $yol = $_.Name -split '\|'
  $im = Imza $yol
  $hedef = $_.Group | ForEach-Object { $a = $_ -split '\|'; $h = $dns[$a[2]]; if ($h) { "$h`:$($a[3])" } else { "$($a[2]):$($a[3])" } } | Sort-Object -Unique
  $R.Add("$ad [$im] $yol"); $R.Add("    -> $(Kisa ($hedef -join ', ') 420)")
  $N.Add("Internete baglanan program: $ad $yol")
  if ($im -cmatch 'IMZA' -or $ad -match $araclar) { $U.Add("Internete baglanan supheli program: $ad [$im] $yol") }
}

Baslik 'DISARIDAN BAGLANTI BEKLEYENLER'
Get-NetTCPConnection -State Listen | Where-Object { $_.LocalAddress -notmatch '^(127\.|::1$)' } | ForEach-Object { $p = Get-Process -Id $_.OwningProcess; "$($_.LocalPort) $($p.ProcessName)" } |
  Sort-Object -Unique | ForEach-Object { $R.Add($_); if ([int](($_ -split ' ')[0]) -lt 49152) { $N.Add("Acik port: $_") } }

Baslik 'UZAKTAN ERISIM'
$rdp = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server').fDenyTSConnections
$R.Add("Uzak Masaustu: $(if ($rdp -eq 0) { 'ACIK' } else { 'kapali' })")
if ($rdp -eq 0) { $U.Add('Uzak Masaustu (RDP) acik, kullanmiyorsan kapat.') }
foreach ($f in "$env:ProgramFiles\TeamViewer\Connections_incoming.txt", "${env:ProgramFiles(x86)}\TeamViewer\Connections_incoming.txt") {
  if (Test-Path $f) {
    Get-Content $f -Tail 5 | ForEach-Object { $R.Add("TeamViewer gelen: $(Kisa $_)") }
    Get-Content $f | ForEach-Object { $a = $_ -split "`t"; if ($a[0]) { "TeamViewer ile baglanan: $($a[0]) $($a[1])" } } | Sort-Object -Unique | ForEach-Object { $N.Add($_) }
  }
}
if ($admin) {
  Get-WinEvent -FilterHashtable @{LogName = 'Microsoft-Windows-TerminalServices-RemoteConnectionManager/Operational'; Id = 1149; StartTime = (Get-Date).AddDays(-7) } | Select-Object -First 10 | ForEach-Object { $R.Add("RDP girisi $($_.TimeCreated): $(Kisa $_.Message)"); $U.Add("RDP ile giris olmus: $($_.TimeCreated)") }
  $hata = @(Get-WinEvent -FilterHashtable @{LogName = 'Security'; Id = 4625; StartTime = (Get-Date).AddDays(-7) })
  $R.Add("Son 7 gunde basarisiz Windows girisi: $($hata.Count)")
  if ($hata.Count -gt 20) { $U.Add("Son 7 gunde $($hata.Count) basarisiz Windows girisi var.") }
}
Get-LocalUser | Where-Object Enabled | ForEach-Object { $R.Add("Acik kullanici: $($_.Name)"); $N.Add("Windows kullanicisi: $($_.Name)") }
Get-LocalGroupMember -SID 'S-1-5-32-544' | ForEach-Object { $N.Add("Yonetici: $($_.Name)") }

Baslik 'ACILISTA CALISANLAR'
foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce') {
  $i = Get-Item $k
  foreach ($v in $i.Property) { $c = [string]$i.GetValue($v); $im = Imza (ExeYolu $c); $R.Add("$v [$im] $(Kisa $c)"); $N.Add("Acilis kaydi: $v $(ExeYolu $c)"); if (Supheli $c $im) { $U.Add("Supheli acilis kaydi: $v [$im] $(Kisa $c)") } }
}
Get-ChildItem "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup" -File | Where-Object Name -ne 'desktop.ini' | ForEach-Object { $R.Add("Baslangic klasoru: $($_.FullName)"); $N.Add("Baslangic klasoru: $($_.FullName)") }
Get-CimInstance -Namespace root\subscription -ClassName CommandLineEventConsumer | ForEach-Object { $R.Add("WMI: $($_.Name) $(Kisa $_.CommandLineTemplate)"); $U.Add("Gizli WMI baslaticisi: $($_.Name)") }
Get-CimInstance -Namespace root\subscription -ClassName ActiveScriptEventConsumer | ForEach-Object { $R.Add("WMI betik: $($_.Name)"); $U.Add("Gizli WMI betigi: $($_.Name)") }

Baslik 'ZAMANLANMIS GOREVLER (Microsoft disi ya da supheli)'
foreach ($t in Get-ScheduledTask) {
  foreach ($a in $t.Actions) {
    if (-not $a.Execute) { continue }
    $c = "$($a.Execute) $($a.Arguments)"; $ms = $t.TaskPath -like '\Microsoft\*'
    $yol = (ExeYolu $a.Execute)
    if ($ms -and $c -notmatch '\\AppData\\|\\Temp\\|\\Users\\|\.(wsf|vbs|hta|jse)\b') { continue }
    if ($yol -notmatch '[\\/]') { $g = Get-Command $yol -CommandType Application | Select-Object -First 1; if ($g) { $yol = $g.Source } }
    $im = Imza $yol
    $R.Add("$($t.TaskPath)$($t.TaskName) [$($t.State), $($t.Principal.UserId)] [$im] $(Kisa $c)")
    $N.Add("Gorev: $($t.TaskPath)$($t.TaskName -replace '\{?[0-9A-Fa-f-]{30,}\}?', '*')")
    if ((Supheli $c $im) -or $ms) { $U.Add("Bakilacak gorev: $($t.TaskName) [$im] $(Kisa $c)") }
  }
}

Baslik 'SERVISLER (Windows klasoru disi)'
Get-CimInstance Win32_Service | Where-Object { $_.PathName -and ($_.State -eq 'Running' -or $_.StartMode -eq 'Auto') } | ForEach-Object {
  $y = ExeYolu $_.PathName
  if ($y -notlike "$env:windir\*") { $im = Imza $y; $R.Add("$($_.Name) [$($_.State)] [$im] $y"); $N.Add("Servis: $($_.Name)"); if ($im -cmatch 'IMZA') { $U.Add("Imzasiz servis: $($_.Name) $y") } }
}

Baslik 'CALISAN SUPHELI PROGRAMLAR'
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -and $_.ProcessId -ne $PID } | ForEach-Object {
  $im = Imza $_.ExecutablePath; $ad = [IO.Path]::GetFileNameWithoutExtension($_.Name)
  if ($im -cmatch 'IMZA' -or $ad -match '^(msbuild|wscript|cscript|mshta|regsvr32|installutil|regasm)$') { $ust = (Get-Process -Id $_.ParentProcessId).ProcessName; $R.Add("$($_.Name) [$im] $($_.ExecutablePath) | baslatan: $ust"); $U.Add("Calisan supheli program: $($_.Name) [$im] $($_.ExecutablePath)") }
}

Baslik 'YENI YA DA SUPHELI DOSYALAR'
$son = (Get-Date).AddDays(-4); $say = 0
$yerler = $env:LOCALAPPDATA, $env:APPDATA, $env:ProgramData, $env:PUBLIC, "$env:USERPROFILE\Downloads" | Select-Object -Unique
Get-ChildItem -LiteralPath $yerler -Recurse -Depth 7 -File -Force | Where-Object {
  ($_.Extension -in '.wsf', '.hta', '.jse', '.vbe') -or ($_.Name -eq 'MSBuild.exe') -or
  ($_.Extension -in '.exe', '.dll', '.scr', '.vbs', '.ps1', '.bat' -and $_.CreationTime -gt $son)
} | Sort-Object CreationTime -Descending | Select-Object -First 400 | ForEach-Object {
  $im = Imza $_.FullName
  if ($im -notmatch '^imzali') {
    $say++
    if ($say -le 60) { $R.Add("$($_.CreationTime.ToString('dd.MM HH:mm')) [$im] $($_.FullName)") }
    if ($_.Extension -in '.wsf', '.hta', '.jse', '.vbe' -or $_.Name -eq 'MSBuild.exe' -or $im -eq 'IMZA BOZUK') {
      $U.Add("Supheli dosya: [$im] $($_.FullName)")
      if ($_.Name -eq 'MSBuild.exe') { $yan = @(Get-ChildItem -LiteralPath $_.DirectoryName -File -Force | Where-Object { $_.Extension -match 'proj$' -or $_.Extension -eq '.resx' } | ForEach-Object { $_.Name }); if ($yan.Count) { $U.Add("   yaninda: $($yan -join ', ')") } }
    }
  }
}
$R.Add("Imzasiz toplam: $say (imzasiz olmak tek basina virus demek degil)")

Baslik 'YUKLU PROGRAMLAR'
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*' |
  Where-Object { $_.DisplayName -and -not $_.ParentKeyName } | Sort-Object InstallDate -Descending | ForEach-Object {
  $R.Add("$($_.InstallDate) | $($_.DisplayName) | $($_.Publisher) | $($_.InstallLocation)"); $N.Add("Program: $($_.DisplayName -replace '[\d.]+', '*')")
  if ($_.DisplayName -match '^(PhysX Runtime|Storage Manager)\b') { $U.Add("Sahte olabilecek program: $($_.DisplayName) | $($_.Publisher) | kurulum $($_.InstallDate)") }
}

Baslik 'TARAYICI UZANTILARI'
foreach ($b in @('Chrome', "$env:LOCALAPPDATA\Google\Chrome\User Data"), @('Edge', "$env:LOCALAPPDATA\Microsoft\Edge\User Data")) {
  Get-ChildItem "$($b[1])\*\Extensions\*\*\manifest.json" | ForEach-Object {
    $j = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $id = $_.Directory.Parent.Name; $ad = $j.name
    if ($ad -match '^__MSG_(.+)__$') { $key = $matches[1]; $l = Get-Content -LiteralPath (Join-Path $_.DirectoryName "_locales\$($j.default_locale)\messages.json") -Raw -Encoding UTF8 | ConvertFrom-Json; if ($l.$key.message) { $ad = $l.$key.message } }
    "$($b[0]): $ad ($id)"
  } | Sort-Object -Unique | ForEach-Object { $R.Add($_); $N.Add("Uzanti: $($_ -replace '^(\w+): .*\((\w+)\)$', '$1 $2') ") }
}

Baslik 'AG AYARLARI'
$h = Get-Content "$env:windir\System32\drivers\etc\hosts" | Where-Object { $_ -match '^\s*[^#\s]' }
foreach ($x in $h) { $R.Add("hosts: $(Kisa $x)"); $N.Add("hosts: $(Kisa $x)") }
$px = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
$R.Add("Proxy acik: $($px.ProxyEnable) | $($px.ProxyServer) | $($px.AutoConfigURL)")
if ($px.ProxyEnable -eq 1 -or $px.AutoConfigURL) { $U.Add("Proxy ayarli: $($px.ProxyServer) $($px.AutoConfigURL)") }
$ds = (Get-DnsClientServerAddress -AddressFamily IPv4 | ForEach-Object { $_.ServerAddresses } | Sort-Object -Unique) -join ', '
$R.Add("DNS: $ds"); $N.Add("DNS: $ds")

# Onceki raporla karsilastir
$onceki = Join-Path $dir 'onceki.txt'
$simdi = $N | ForEach-Object { $_.Trim() } | Sort-Object -Unique
$yeni = @()
if (Test-Path $onceki) { $eski = @(Get-Content $onceki -Encoding UTF8); $yeni = @($simdi | Where-Object { $eski -notcontains $_ }); $karsi = "$($yeni.Count) yeni kayit" } else { $karsi = 'ilk rapor, karsilastirma bir sonrakinde' }
$simdi | Set-Content $onceki -Encoding UTF8

$son = @("BILGISAYAR KONTROL RAPORU", "Uyari: $($U.Count) | Onceki rapora gore: $karsi", '', '== UYARILAR')
if ($U.Count) { $son += $U | Select-Object -Unique | ForEach-Object { "! $_" } } else { $son += 'yok' }
$son += '', '== ONCEKI RAPORDAN SONRA YENI CIKANLAR'
if ($yeni.Count) { $son += $yeni | ForEach-Object { "+ $_" } } else { $son += 'yok' }
$dosya = Join-Path $dir "rapor_$stamp.txt"
($son + $R) | Set-Content $dosya -Encoding UTF8
Write-Host "Bitti: $dosya"
Start-Process notepad.exe $dosya
