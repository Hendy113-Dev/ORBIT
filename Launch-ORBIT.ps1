# ORBIT local launcher
# Run from the extracted ORBIT folder in Windows PowerShell:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Launch-ORBIT.ps1
$ErrorActionPreference = "Stop"
$scriptPath = Join-Path $PSScriptRoot "src\ORBIT.ps1"
if (-not (Test-Path -LiteralPath $scriptPath)) {
    throw "ORBIT application file not found: $scriptPath"
}
if ($PSVersionTable.PSVersion.Major -lt 5) {
    throw "ORBIT requires Windows PowerShell 5.1 or later."
}
& $scriptPath
