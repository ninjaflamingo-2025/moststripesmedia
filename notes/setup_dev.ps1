
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

# ============================================================
# 1. CONFIGURATION
# ============================================================

$nodeVersion    = "v26.14.0"
$nppVersion     = "8.9.9.1"
$mongoVersion   = "9.0.8"
$mongoshVersion = "2.14.3"

$nodeURL    = "https://nodejs.org/dist/$nodeVersion/node-$nodeVersion-x64.msi"
$nppURL     = "https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v$nppVersion/npp.$nppVersion.Installer.x64.exe"
$mongoURL   = "https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-$mongoVersion-signed.msi"
$mongoshURL = "https://downloads.mongodb.com/compass/mongosh-$mongoshVersion-x64.msi"

# Temporary installer directory
$tempDir = $env:TEMP

$nodePath    = Join-Path $tempDir "node.msi"
$nppPath     = Join-Path $tempDir "notepad++.exe"
$mongoPath   = Join-Path $tempDir "mongodb.msi"
$mongoshPath = Join-Path $tempDir "mongosh.msi"

# ============================================================
# 2. DIRECTORY STRUCTURE
# ============================================================

$docsDir = [Environment]::GetFolderPath("MyDocuments")
$devDir  = Join-Path $docsDir "dev"

$nodeDir    = Join-Path $devDir "nodejs"
$nppDir     = Join-Path $devDir "notepad++"
$mongoDir   = Join-Path $devDir "mongodb"
$mongoshDir = Join-Path $devDir "mongosh"

$dataDbDir = Join-Path $mongoDir "data\db"
$logDir    = Join-Path $mongoDir "log"

$mongodCfg = Join-Path $mongoDir "mongod.cfg"

New-Item -ItemType Directory -Force -Path @(
    $devDir,
    $nodeDir,
    $nppDir,
    $mongoDir,
    $mongoshDir,
    $dataDbDir,
    $logDir
) | Out-Null

Write-Host "`nDevelopment directory: $devDir" -ForegroundColor Cyan

# ============================================================
# 3. DOWNLOAD INSTALLERS
# ============================================================

$downloads = @(
    @{ Name = "Node.js"; URL = $nodeURL; Path = $nodePath },
    @{ Name = "Notepad++"; URL = $nppURL; Path = $nppPath },
    @{ Name = "MongoDB Server"; URL = $mongoURL; Path = $mongoPath },
    @{ Name = "MongoDB Shell"; URL = $mongoshURL; Path = $mongoshPath }
)

foreach ($item in $downloads) {

    Write-Host "`nDownloading $($item.Name)..." -ForegroundColor Cyan

    Invoke-WebRequest -Uri $item.URL -OutFile $item.Path

    if (!(Test-Path $item.Path) -or (Get-Item $item.Path).Length -eq 0) {
        throw "Download failed: $($item.Name)"
    }

    Write-Host "Downloaded successfully." -ForegroundColor Green
}

# ============================================================
# 4. MSI ADMINISTRATIVE EXTRACTION FUNCTION
# ============================================================

function Expand-MsiPackage {

    param(
        [Parameter(Mandatory)]
        [string]$Installer,

        [Parameter(Mandatory)]
        [string]$Destination,

        [Parameter(Mandatory)]
        [string]$Name
    )

    Write-Host "`nExtracting $Name..." -ForegroundColor Cyan

    $arguments = "/a `"$Installer`" /qn TARGETDIR=`"$Destination`""

    $process = Start-Process `
        -FilePath "msiexec.exe" `
        -ArgumentList $arguments `
        -Wait `
        -PassThru

    if ($process.ExitCode -notin @(0, 3010)) {
        throw "$Name extraction failed. MSI exit code: $($process.ExitCode)"
    }

    Write-Host "$Name extracted successfully." -ForegroundColor Green
}

# ============================================================
# 5. EXTRACT / INSTALL PACKAGES
# ============================================================

# Node.js
Expand-MsiPackage `
    -Installer $nodePath `
    -Destination $nodeDir `
    -Name "Node.js"

# MongoDB Server
Expand-MsiPackage `
    -Installer $mongoPath `
    -Destination $mongoDir `
    -Name "MongoDB Server"

# MongoDB Shell
Expand-MsiPackage `
    -Installer $mongoshPath `
    -Destination $mongoshDir `
    -Name "MongoDB Shell"

# Notepad++ (NSIS silent installation)
Write-Host "`nInstalling Notepad++..." -ForegroundColor Cyan

$nppProcess = Start-Process `
    -FilePath $nppPath `
    -ArgumentList "/S /D=$nppDir" `
    -Wait `
    -PassThru

if ($nppProcess.ExitCode -ne 0) {
    throw "Notepad++ installation failed. Exit code: $($nppProcess.ExitCode)"
}

Write-Host "Notepad++ installed successfully." -ForegroundColor Green

# ============================================================
# 6. CREATE MONGODB CONFIGURATION
# ============================================================

Write-Host "`nCreating MongoDB configuration..." -ForegroundColor Cyan

$mongodCfgContent = @"
storage:
  dbPath: "$($dataDbDir -replace '\\','/')"

systemLog:
  destination: file
  logAppend: true
  path: "$((Join-Path $logDir 'mongod.log') -replace '\\','/')"

net:
  port: 27017
  bindIp: 127.0.0.1
"@

Set-Content -Path $mongodCfg -Value $mongodCfgContent -Encoding UTF8

Write-Host "MongoDB configuration created: $mongodCfg" -ForegroundColor Green

# ============================================================
# 7. FIND EXECUTABLES RECURSIVELY
# ============================================================

Write-Host "`nSearching for executable files..." -ForegroundColor Cyan

function Find-Executable {

    param(
        [string]$Directory,
        [string]$FileName
    )

    $result = Get-ChildItem `
        -Path $Directory `
        -Filter $FileName `
        -File `
        -Recurse `
        -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if (!$result) {
        throw "$FileName was not found inside $Directory"
    }

    return $result
}

# IMPORTANT:
# Node.js can be nested inside PFiles64\nodejs.
# Recursive discovery handles this automatically.

$nodeExe = Find-Executable $nodeDir "node.exe"
$npmExe = Find-Executable $nodeDir "npm.cmd"

$mongodExe = Find-Executable $mongoDir "mongod.exe"
$mongoshExe = Find-Executable $mongoshDir "mongosh.exe"

$nppExe = Find-Executable $nppDir "notepad++.exe"

# Display actual executable locations

Write-Host "`n--- Executable Locations ---" -ForegroundColor Yellow

Write-Host "Node.js:    $($nodeExe.FullName)" -ForegroundColor Green
Write-Host "npm:        $($npmExe.FullName)" -ForegroundColor Green
Write-Host "MongoDB:    $($mongodExe.FullName)" -ForegroundColor Green
Write-Host "mongosh:    $($mongoshExe.FullName)" -ForegroundColor Green
Write-Host "Notepad++:  $($nppExe.FullName)" -ForegroundColor Green

# ============================================================
# 8. CONFIGURE USER PATH
# ============================================================

Write-Host "`nConfiguring User PATH..." -ForegroundColor Cyan

$pathsToAdd = @(
    $nodeExe.DirectoryName,
    $npmExe.DirectoryName,
    "$env:APPDATA\npm",
    $nppExe.DirectoryName,
    $mongodExe.DirectoryName,
    $mongoshExe.DirectoryName
) | Where-Object { $_ } | Select-Object -Unique

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")

$existingPaths = @(
    $userPath -split ';' |
    Where-Object { $_.Trim() }
)

foreach ($path in $pathsToAdd) {

    $exists = $existingPaths | Where-Object {
        $_.Trim().TrimEnd('\') -ieq $path.Trim().TrimEnd('\')
    }

    if (!$exists) {

        $existingPaths += $path

        Write-Host "Added: $path" -ForegroundColor Green
    }
    else {
        Write-Host "Already exists: $path" -ForegroundColor DarkGray
    }
}

# Save persistent User PATH

$newUserPath = $existingPaths -join ';'

[Environment]::SetEnvironmentVariable(
    "Path",
    $newUserPath,
    "User"
)

# Update current PowerShell session

$env:Path = (
    @($env:Path -split ';') + $pathsToAdd |
    Select-Object -Unique
) -join ';'

# ============================================================
# 9. CONFIGURE MONGOD_CONFIG ENVIRONMENT VARIABLE
# ============================================================

[Environment]::SetEnvironmentVariable(
    "MONGOD_CONFIG",
    $mongodCfg,
    "User"
)

$env:MONGOD_CONFIG = $mongodCfg

Write-Host "`nMONGOD_CONFIG configured:" -ForegroundColor Green
Write-Host $mongodCfg

# ============================================================
# 10. CLEAN TEMPORARY INSTALLERS
# ============================================================

Write-Host "`nCleaning temporary installers..." -ForegroundColor Cyan

Remove-Item @(
    $nodePath,
    $nppPath,
    $mongoPath,
    $mongoshPath
) -Force -ErrorAction SilentlyContinue

Write-Host "Temporary installers removed." -ForegroundColor Green

# ============================================================
# 11. VERIFY INSTALLATIONS
# ============================================================

Write-Host "`n========================================" -ForegroundColor Yellow
Write-Host "       INSTALLATION VERIFICATION       " -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Yellow

Write-Host "`nNode.js version:"
& $nodeExe.FullName --version

Write-Host "`nnpm version:"
& $npmExe.FullName --version

Write-Host "`nMongoDB Server version:"
& $mongodExe.FullName --version

Write-Host "`nMongoDB Shell version:"
& $mongoshExe.FullName --version

Write-Host "`nNotepad++ executable:"
Write-Host $nppExe.FullName

Write-Host "`nMongoDB configuration:"
Write-Host $env:MONGOD_CONFIG

Write-Host "`n========================================" -ForegroundColor Green
Write-Host " INSTALLATION COMPLETED SUCCESSFULLY " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

Write-Host "`nClose and reopen CMD to refresh its environment." -ForegroundColor Yellow


# ============================================================
# 12. START DB 
# ============================================================
# mongod --config "$env:MONGOD_CONFIG"
# mongosh
