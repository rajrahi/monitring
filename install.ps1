# launch-master.ps1
# One-command usage: irm https://your-host/launch-master.ps1 | iex

# Google Drive direct link (your file ID)
$ZIP_URL = "https://drive.google.com/uc?export=download&id=1HttXY5rlK7wrLbGL-U6FMBn6rkLurZAu"

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$baseFolder = "$env:TEMP\master-run-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
$zipPath    = "$baseFolder\payload.zip"

Write-Host "Creating temp folder..." -ForegroundColor DarkGray
New-Item -ItemType Directory -Path $baseFolder -Force | Out-Null

Write-Host "Downloading ZIP from Google Drive..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $ZIP_URL -OutFile $zipPath -UseBasicParsing

Write-Host "Extracting ZIP..." -ForegroundColor Cyan
Expand-Archive -Path $zipPath -DestinationPath $baseFolder -Force

Write-Host "Deleting ZIP file..." -ForegroundColor DarkGray
Remove-Item $zipPath -Force -ErrorAction SilentlyContinue

# Try to locate master_start.*
$patterns = @("master_start.bat", "master_start.cmd", "master_start.exe", "master_start.ps1")

$executable = $null
foreach ($pat in $patterns) {
    $found = Get-ChildItem -Path $baseFolder -Recurse -File -Filter $pat -ErrorAction SilentlyContinue |
             Select-Object -First 1 -ExpandProperty FullName
    if ($found) {
        $executable = $found
        break
    }
}

if (-not $executable) {
    Write-Host "`nERROR: No master_start.(bat|cmd|exe|ps1) found" -ForegroundColor Red
    Write-Host "Extracted content:" -ForegroundColor Yellow
    Get-ChildItem $baseFolder -Recurse | Select-Object FullName | Format-Table -AutoSize
    Write-Host "`nFolder location: $baseFolder" -ForegroundColor Cyan
    Read-Host "Press Enter to exit"
    exit 1
}

# ────────────────────────────────────────────────
# Change directory into the extracted folder
# ────────────────────────────────────────────────
$workingDir = Split-Path $executable -Parent
Set-Location $workingDir
Write-Host "`nChanged directory to: $workingDir" -ForegroundColor Magenta

Write-Host "Found → $(Split-Path $executable -Leaf)" -ForegroundColor Green
Write-Host "Running..." -ForegroundColor Cyan

$ext = [IO.Path]::GetExtension($executable).ToLowerInvariant()

try {
    if ($ext -eq '.ps1') {
        powershell.exe -NoProfile -ExecutionPolicy Bypass -File $executable
    }
    elseif ($ext -in '.bat','.cmd') {
        cmd /c "`"$executable`""
    }
    else {
        # .exe or unknown executable type
        Start-Process -FilePath $executable -Wait -NoNewWindow
    }
}
catch {
    Write-Host "Execution failed: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`nFinished." -ForegroundColor Green
Write-Host "Files are still here: $baseFolder" -ForegroundColor Cyan
Write-Host "(you are currently in: $(Get-Location))" -ForegroundColor DarkCyan

Read-Host "Press Enter to close"