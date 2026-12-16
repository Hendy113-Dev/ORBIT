# ORBIT local launcher
# Run from the extracted ORBIT folder:
# powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Launch-ORBIT.ps1
$ErrorActionPreference = "Stop"
if ($env:OS -ne "Windows_NT") { throw "ORBIT requires Windows 10 or later." }
if ($PSVersionTable.PSVersion.Major -lt 5) { throw "ORBIT requires Windows PowerShell 5.1 or later." }
$scriptPath = Join-Path $PSScriptRoot "src\ORBIT.ps1"
if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) { throw "ORBIT application file not found: $scriptPath" }
try { & $scriptPath } catch { Write-Error "ORBIT failed to start: $($_.Exception.Message)"; exit 1 }
