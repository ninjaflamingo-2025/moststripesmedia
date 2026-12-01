$ErrorActionPreference = "Stop"

# Stop-Service -Name "TeamViewer"
# Stop-Process -Name "TeamViewer*" -Force
# mongod --config "$env:MONGOD_CONFIG"
# Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -name "fDenyTSConnections" -value 1
# Disable-NetFirewallRule -DisplayGroup "Remote Desktop"
# Stop-Service -Name "TermService" -Force
# Set-Service -Name "TermService" -StartupType Disabled


# 1. Define URLs (Fixed duplicate variable name for MongoDB path)
$nodeURL    = "https://nodejs.org/dist/v26.14.0/node-v26.14.0-x64.msi"
$nppURL     = "https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.9.9.1/npp.8.9.9.1.Installer.x64.exe"
$mongoURL   = "https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-9.0.8-signed.msi"
$mongoshURL = "https://downloads.mongodb.com/compass/mongosh-2.14.3-x64.msi"

$nodePath    = "$env:TEMP\node-v26.14.0-x64.msi"
$nppPath     = "$env:TEMP\npp.8.9.9.1.Installer.x64.exe"
$mongoPath   = "$env:TEMP\mongodb-windows-x86_64-9.0.8-signed.msi"
$mongoshPath = "$env:TEMP\mongosh-2.14.3-x64.msi"

# 2. Define Target Directories under Documents\dev
$docsDir    = [Environment]::GetFolderPath("MyDocuments")
$devDir     = Join-Path $docsDir "dev"
$nodeDir    = Join-Path $devDir "nodejs"
$nppDir     = Join-Path $devDir "notepad++"
$mongoDir   = Join-Path $devDir "mongodb"
$mongoshDir = Join-Path $devDir "mongosh"
$dataDbDir  = Join-Path $mongoDir "data\db"
$logDir     = Join-Path $mongoDir "log"

New-Item -ItemType Directory -Force -Path $devDir, $mongoDir, $mongoshDir, $nppDir, $dataDbDir, $logDir | Out-Null

# 3. Download all installers
$downloads = @(
    @{ Name = "Node.js";        Url = $nodeURL;    Dest = $nodePath },
    @{ Name = "Notepad++";      Url = $nppURL;     Dest = $nppPath },
    @{ Name = "MongoDB Server"; Url = $mongoURL;   Dest = $mongoPath },
    @{ Name = "MongoDB Shell";  Url = $mongoshURL; Dest = $mongoshPath }
)
$ProgressPreference = 'SilentlyContinue'
foreach ($item in $downloads) {
    Write-Host "Downloading $($item.Name)..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $item.Url -OutFile $item.Dest
}

# 4. Install / Extract Packages
Write-Host "Extracting Node.js to $nodeDir..." -ForegroundColor Cyan
Start-Process "msiexec.exe" -ArgumentList "/a `"$nodePath`" /qn TARGETDIR=`"$devDir`"" -Wait
Remove-Item (Join-Path $devDir "node-v26.14.0-x64.msi") -Force -ErrorAction SilentlyContinue

Write-Host "Extracting MongoDB Server to $mongoDir..." -ForegroundColor Cyan
Start-Process "msiexec.exe" -ArgumentList "/a `"$mongoPath`" /qn TARGETDIR=`"$mongoDir`"" -Wait
Remove-Item (Join-Path $mongoDir "mongodb-windows-x86_64-9.0.8-signed.msi") -Force -ErrorAction SilentlyContinue

Write-Host "Extracting MongoDB Shell (mongosh) to $mongoshDir..." -ForegroundColor Cyan
Start-Process "msiexec.exe" -ArgumentList "/a `"$mongoshPath`" /qn TARGETDIR=`"$mongoshDir`"" -Wait
Remove-Item (Join-Path $mongoshDir "mongosh-2.14.3-x64.msi") -Force -ErrorAction SilentlyContinue

Write-Host "Installing Notepad++ to $nppDir..." -ForegroundColor Cyan
# Note: /D must be the last parameter and must NOT have quotes around the path in NSIS
Start-Process $nppPath -ArgumentList "/S /D=$nppDir" -Wait

# Clean up temp installers
Remove-Item $nodePath, $nppPath, $mongoPath, $mongoshPath -Force -ErrorAction SilentlyContinue

# 5. Create MongoDB config file pointing to data\db
$mongodCfg = Join-Path $mongoDir "mongod.cfg"
@"
storage:
  dbPath: $dataDbDir
systemLog:
  destination: file
  logAppend: true
  path: $(Join-Path $logDir "mongod.log")
net:
  port: 27017
  bindIp: 127.0.0.1
"@ | Set-Content -Path $mongodCfg -Encoding UTF8

# 6. Locate exact binary folders (handles nested MSI structures) and update User PATH
$mongodExe  = Get-ChildItem -Path $mongoDir -Filter "mongod.exe" -Recurse | Select-Object -First 1
$mongoshExe = Get-ChildItem -Path $mongoshDir -Filter "mongosh.exe" -Recurse | Select-Object -First 1

$pathsToAdd = @(
    $nodeDir,
    "$env:APPDATA\npm",
    $nppDir,
    $mongodExe.DirectoryName,
    $mongoshExe.DirectoryName
)

$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")

foreach ($p in $pathsToAdd) {
    if ($p -and ($currentPath -notlike "*$p*")) {
        $currentPath = "$currentPath;$p".TrimStart(';')
        [Environment]::SetEnvironmentVariable("Path", $currentPath, "User")
        $env:Path += ";$p"
        Write-Host "Added to User PATH: $p" -ForegroundColor Green
    }
}

# Set MONGOD_CONFIG environment variable for easy startup
[Environment]::SetEnvironmentVariable("MONGOD_CONFIG", $mongodCfg, "User")
$env:MONGOD_CONFIG = $mongodCfg
Write-Host "Set MONGOD_CONFIG = $mongodCfg" -ForegroundColor Green

# 7. Verify Installations
Write-Host "`n--- Verification ---" -ForegroundColor Yellow
Write-Host "Node version:    $(node -v)"
Write-Host "npm version:     $(npm -v)"
Write-Host "mongod path:     $($mongodExe.FullName)"
Write-Host "mongosh version: $(mongosh --version)"
Write-Host "Notepad++ path:  $(Join-Path $nppDir 'notepad++.exe')"
