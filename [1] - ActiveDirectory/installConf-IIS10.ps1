# =================================================================
# installConf-IIS10.ps1 — Installation et configuration IIS 10
# Script idempotent : exécutable sans limite, sans effet de bord
# Cible : Windows Server 2022  —  ASP.NET 4.8  —  Pool dédié
# =================================================================
 
Import-Module ServerManager
 
# ── MODULES ──────────────────────────────────────────────────────
if (-not (Get-WindowsFeature Web-Scripting-Tools).Installed) {
    Install-WindowsFeature Web-Scripting-Tools | Out-Null
}
Import-Module WebAdministration
Write-Host "=== Installation IIS 10 ==="
 
# ── COMPOSANTS IIS ───────────────────────────────────────────────
$features = @(
    "Web-Server","Web-WebServer","Web-Common-Http",
    "Web-Default-Doc","Web-Dir-Browsing","Web-Http-Errors",
    "Web-Static-Content","Web-Http-Redirect",
    "Web-Health","Web-Http-Logging","Web-Log-Libraries",
    "Web-Request-Monitor","Web-Http-Tracing",
    "Web-Performance","Web-Stat-Compression","Web-Dyn-Compression",
    "Web-Security","Web-Filtering",
    "Web-Basic-Auth","Web-Windows-Auth",
    "Web-App-Dev","Web-Net-Ext45","Web-Asp-Net45",
    "Web-ISAPI-Ext","Web-ISAPI-Filter",
    "Web-Mgmt-Tools","Web-Mgmt-Console"
)
foreach ($f in $features) {
    if (-not (Get-WindowsFeature $f).Installed) {
        Install-WindowsFeature $f | Out-Null
    }
}
 
# ── POOL APPLICATIF ──────────────────────────────────────────────
$appPoolName = "AppPool-Prod"
if (-not (Test-Path "IIS:\AppPools\$appPoolName")) {
    New-WebAppPool $appPoolName | Out-Null
}
Set-ItemProperty "IIS:\AppPools\$appPoolName" managedRuntimeVersion "v4.0"
Set-ItemProperty "IIS:\AppPools\$appPoolName" processModel.identityType ApplicationPoolIdentity
Set-ItemProperty "IIS:\AppPools\$appPoolName" managedPipelineMode Integrated
 
# ── SITE IIS ─────────────────────────────────────────────────────
$siteName = "Intranet"
$physicalPath = "E:\inetpub\wwwroot\intranet"
$port = 8080
if (-not (Test-Path $physicalPath)) {
    New-Item -Path $physicalPath -ItemType Directory | Out-Null
}
if (-not (Get-Website -Name $siteName -ErrorAction SilentlyContinue)) {
    New-Website `
        -Name $siteName `
        -Port $port `
        -PhysicalPath $physicalPath `
        -ApplicationPool $appPoolName | Out-Null
}
 
# ── PAGE ASP.NET DE TEST ─────────────────────────────────────────
$testFile = "$physicalPath\Test.aspx"
if (-not (Test-Path $testFile)) {
@"
<%@ Page Language="C#" %>
<!DOCTYPE html>
<html>
  <head><title>Test ASP.NET</title></head>
  <body>
    <h2>ASP.NET fonctionne !</h2>
    <p>Serveur   : <%= Environment.MachineName %></p>
    <p>Date/Heure : <%= DateTime.Now %></p>
    <p>Version .NET : <%= Environment.Version %></p>
  </body>
</html>
"@ | Out-File -Encoding UTF8 $testFile
}
 
# ── REDÉMARRAGE IIS ──────────────────────────────────────────────
iisreset | Out-Null
Write-Host "=== IIS prêt ==="
Write-Host " TEST : http://safeplace.polygraphs.local:$port/Test.aspx"
 
