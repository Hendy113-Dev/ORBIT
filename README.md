# ORBIT — Windows System Management Suite (starter)

A purple/black Windows desktop dashboard built with Windows PowerShell 5.1 and WPF.

## Included
- Hardware overview (CPU, motherboard model, BIOS version, RAM, GPU and physical drive models)
- Network adapter and IP configuration overview
- Basic diagnostics (uptime, free RAM, Secure Boot availability and TPM status)
- Exportable text report in `Documents\ORBIT Reports`

## Privacy and safety
This starter is read-only. It does **not** randomize, spoof, mask, rewrite, or otherwise change hardware identifiers. It intentionally avoids collecting serial numbers and unique device identifiers. It does not interact with anti-cheat software.

## Run locally
1. Extract the ZIP.
2. Open Windows PowerShell.
3. Change directory to the extracted folder.
4. Run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Launch-ORBIT.ps1
```

Windows PowerShell 5.1 on Windows 10/11 is recommended. Some diagnostics may require an elevated PowerShell session or supported firmware.

## GitHub hosting
The repository contains the source code. Review scripts before running them. Avoid piping remote scripts directly into PowerShell; download and inspect them first.
