# ORBIT — Windows System Management Suite

Version 0.2.0 · Windows 10/11 · Windows PowerShell 5.1+ · WPF

ORBIT is a local, read-only Windows inspection dashboard.

## Features
- Dashboard: OS, CPU, RAM, uptime and system-drive summary
- Hardware overview: CPU, motherboard, BIOS, graphics and physical drive models
- Network adapters, link status and IP configuration
- Diagnostics: uptime, free RAM, Secure Boot and TPM status
- Storage volumes and supported physical disk health status
- Running processes sorted by memory use
- Common startup Run-key inventory (read-only)
- Recent Windows System event-log errors (last 24 hours)
- Battery status where Windows reports a battery
- Combined text report exported to Documents\ORBIT Reports

## Run
Extract the project, open Windows PowerShell and run:

    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Launch-ORBIT.ps1

No installation is required. Some information depends on Windows edition, permissions, firmware and drivers.

## Privacy and safety
ORBIT is deliberately read-only. It does not randomize, spoof, mask, rewrite or otherwise change hardware identifiers. It does not modify firmware, TPM, Secure Boot, network configuration, services, startup entries or anti-cheat software. It avoids collecting serial numbers and unique device identifiers.

Reports are saved locally. Review a report before sharing it because it contains device and network configuration details.

## Structure
- Launch-ORBIT.ps1 — local launcher
- src/ORBIT.ps1 — WPF application and diagnostic modules
