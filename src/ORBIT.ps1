# ORBIT v0.2.0 - read-only Windows System Management Suite
$ErrorActionPreference = "Continue"
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$NL = [Environment]::NewLine

function Get-Hardware {
  $os=Get-CimInstance Win32_OperatingSystem; $cs=Get-CimInstance Win32_ComputerSystem
  $cpu=Get-CimInstance Win32_Processor | Select-Object -First 1
  $bios=Get-CimInstance Win32_BIOS; $board=Get-CimInstance Win32_BaseBoard | Select-Object -First 1
  $g=(Get-CimInstance Win32_VideoController | ForEach-Object { "  - $($_.Name)" }) -join $NL
  $d=(Get-CimInstance Win32_DiskDrive | ForEach-Object { "  - $($_.Model) | $([math]::Round($_.Size/1GB,1)) GB" }) -join $NL
  return @"
DEVICE
  Name: $env:COMPUTERNAME
  Manufacturer: $($cs.Manufacturer)
  Model: $($cs.Model)

WINDOWS
  $($os.Caption) | Version $($os.Version) | Build $($os.BuildNumber)
  Architecture: $($os.OSArchitecture)

PROCESSOR
  $($cpu.Name)
  Cores: $($cpu.NumberOfCores) | Logical processors: $($cpu.NumberOfLogicalProcessors)

MEMORY
  $([math]::Round($cs.TotalPhysicalMemory/1GB,1)) GB installed

MOTHERBOARD / BIOS
  Board: $($board.Manufacturer) $($board.Product)
  BIOS: $($bios.Manufacturer) $($bios.SMBIOSBIOSVersion)

GRAPHICS
$g

PHYSICAL DRIVES
$d

Serial numbers and unique hardware identifiers are intentionally not collected.
"@
}
function Get-Network {
  $a=(Get-NetAdapter -ErrorAction SilentlyContinue | ForEach-Object { "  - $($_.Name) | $($_.Status) | $($_.LinkSpeed) | $($_.InterfaceDescription)" }) -join $NL
  $i=(Get-NetIPConfiguration -ErrorAction SilentlyContinue | ForEach-Object {
    $v=($_.IPv4Address | ForEach-Object IPAddress) -join ", "
    $gw=($_.IPv4DefaultGateway | ForEach-Object NextHop) -join ", "
    if($v -or $gw) { "  - $($_.InterfaceAlias) | IPv4: $v | Gateway: $gw" }
  }) -join $NL
  return "NETWORK ADAPTERS$NL$a$NL$NLIP CONFIGURATION$NL$i$NL$NLNo network settings or identifiers are changed."
}
function Get-Diagnostics {
  $os=Get-CimInstance Win32_OperatingSystem; $up=(Get-Date)-$os.LastBootUpTime
  $sb=try { Confirm-SecureBootUEFI } catch { "Unavailable / unsupported" }
  $t=try { $x=Get-Tpm; "Present: $($x.TpmPresent); Ready: $($x.TpmReady); Enabled: $($x.TpmEnabled)" } catch { "Unavailable" }
  $drive=Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"
  return @"
SYSTEM DIAGNOSTICS
  PowerShell: $($PSVersionTable.PSVersion)
  Uptime: $([int]$up.TotalDays) days, $($up.Hours) hours
  Free RAM: $([math]::Round($os.FreePhysicalMemory/1MB,2)) GB
  System drive: $([math]::Round($drive.FreeSpace/1GB,1)) GB free of $([math]::Round($drive.Size/1GB,1)) GB
  Secure Boot: $sb
  TPM: $t

Informational checks only. No settings are changed.
"@
}
function Get-Storage {
  $vol=Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object {
    $pct=if($_.Size){[math]::Round((($_.Size-$_.FreeSpace)/$_.Size)*100,1)}else{0}
    "  $($_.DeviceID) $($_.VolumeName) | $([math]::Round($_.FreeSpace/1GB,1)) GB free / $([math]::Round($_.Size/1GB,1)) GB | $pct% used"
  }
  $phy=try { Get-PhysicalDisk | ForEach-Object { "  $($_.FriendlyName) | $($_.MediaType) | $($_.HealthStatus) | $([math]::Round($_.Size/1GB,1)) GB" } } catch { @("  Physical disk health data unavailable.") }
  return "VOLUME SPACE$NL$($vol -join $NL)$NL$NLPHYSICAL DISK STATUS$NL$($phy -join $NL)$NL$NLHealth reporting depends on hardware and storage drivers."
}
function Get-Processes {
  $p=Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 30 | ForEach-Object { "  {0,-28} {1,8} MB" -f $_.ProcessName,[math]::Round($_.WorkingSet64/1MB,1) }
  return "TOP 30 PROCESSES BY MEMORY$NL$($p -join $NL)$NL$NLLive snapshot; values change as apps run."
}
function Get-Startup {
  $loc=@(
    @{N="Current user";P="HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"},
    @{N="All users";P="HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"},
    @{N="32-bit all users";P="HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"}
  )
  $out=foreach($l in $loc){ if(Test-Path $l.P){$pr=Get-ItemProperty $l.P; foreach($v in $pr.PSObject.Properties){if($v.Name -notmatch '^PS(Path|ParentPath|ChildName|Drive|Provider)$'){"  [$($l.N)] $($v.Name) : $($v.Value)"}}}}
  if(-not $out){$out=@("  No common Run-key entries found.")}
  return "STARTUP INVENTORY$NL$($out -join $NL)$NL$NLRead-only view of common Run keys. No entries are modified."
}
function Get-Events {
  try {
    $ev=Get-WinEvent -FilterHashtable @{LogName="System";Level=2;StartTime=(Get-Date).AddDays(-1)} -MaxEvents 25 -ErrorAction Stop
    $lines=$ev | ForEach-Object {$m=($_.Message -replace '\s+',' ');if($m.Length -gt 220){$m=$m.Substring(0,220)+"..."};"  [$($_.TimeCreated)] Event $($_.Id) $($_.ProviderName)$NL      $m"}
    if(-not $lines){$lines=@("  No System log errors found in the last 24 hours.")}
  } catch {$lines=@("  Could not read event log: $($_.Exception.Message)")}
  return "RECENT WINDOWS SYSTEM ERRORS (24 HOURS)$NL$($lines -join ($NL+$NL))$NL$NLEvent messages are clues, not proof of a fault."
}
function Get-Battery {
  $b=Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue
  if(-not $b){return "BATTERY STATUS$NL  No battery detected. Normal on desktop PCs."}
  $r=$b | ForEach-Object {"  $($_.Name) | Status code: $($_.BatteryStatus) | Charge: $($_.EstimatedChargeRemaining)%"}
  return "BATTERY STATUS$NL$($r -join $NL)"
}
function Get-FullReport {
  return "ORBIT REPORT - $(Get-Date)$NL$NLHARDWARE$NL$(Get-Hardware)$NL$NLNETWORK$NL$(Get-Network)$NL$NLDIAGNOSTICS$NL$(Get-Diagnostics)$NL$NLSTORAGE$NL$(Get-Storage)$NL$NLPROCESSES$NL$(Get-Processes)$NL$NLSTARTUP$NL$(Get-Startup)$NL$NLEVENTS$NL$(Get-Events)$NL$NLBATTERY$NL$(Get-Battery)"
}

[xml]$xaml=@"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="ORBIT | System Management" Height="750" Width="1120" MinHeight="640" MinWidth="930" WindowStartupLocation="CenterScreen" Background="#090A10" Foreground="#F4F1FA" FontFamily="Segoe UI">
 <Window.Resources><Style TargetType="Button"><Setter Property="Background" Value="#211A2D"/><Setter Property="Foreground" Value="#F4F1FA"/><Setter Property="BorderBrush" Value="#49345F"/><Setter Property="Padding" Value="12,9"/><Setter Property="Margin" Value="0,0,0,7"/><Setter Property="HorizontalContentAlignment" Value="Left"/><Setter Property="Cursor" Value="Hand"/></Style></Window.Resources>
 <Grid Margin="22"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <DockPanel Grid.Row="0" Margin="0,0,0,18"><StackPanel><TextBlock Text="ORBIT" FontSize="31" FontWeight="Bold" Foreground="#D49AFF"/><TextBlock Text="SYSTEM MANAGEMENT SUITE  /  VERSION 0.2.0" FontSize="10" Foreground="#9691A5"/></StackPanel><Border DockPanel.Dock="Right" Background="#183629" CornerRadius="12" Padding="12,7" VerticalAlignment="Center"><TextBlock Text="● LOCAL • READ ONLY" Foreground="#8DE0B2" FontSize="11"/></Border></DockPanel>
  <Grid Grid.Row="1"><Grid.ColumnDefinitions><ColumnDefinition Width="230"/><ColumnDefinition Width="18"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
   <Border Grid.Column="0" Background="#12121B" CornerRadius="14" Padding="13"><ScrollViewer><StackPanel>
    <TextBlock Text="OVERVIEW" Foreground="#8F899F" FontSize="10" Margin="2,0,0,10"/>
    <Button Name="DashboardBtn" Content="  ◈   Dashboard"/><Button Name="HardwareBtn" Content="  ◉   Hardware overview"/><Button Name="NetworkBtn" Content="  ◎   Network"/><Button Name="DiagnosticsBtn" Content="  ✓   Diagnostics"/>
    <TextBlock Text="INSPECTION TOOLS" Foreground="#8F899F" FontSize="10" Margin="2,10,0,10"/>
    <Button Name="StorageBtn" Content="  ▤   Storage &amp; disk health"/><Button Name="ProcessesBtn" Content="  ▥   Running processes"/><Button Name="StartupBtn" Content="  ↗   Startup inventory"/><Button Name="EventsBtn" Content="  ⚠   Recent Windows errors"/><Button Name="BatteryBtn" Content="  ▰   Battery status"/>
    <TextBlock Text="REPORTING" Foreground="#8F899F" FontSize="10" Margin="2,10,0,10"/><Button Name="ExportBtn" Content="  ↓   Export full report"/>
    <TextBlock Text="ORBIT inspects only. It does not alter device IDs, firmware, security settings, services or anti-cheat software." TextWrapping="Wrap" Foreground="#AAA4B5" FontSize="11" Margin="2,12,2,2"/>
   </StackPanel></ScrollViewer></Border>
   <Border Grid.Column="2" Background="#12121B" CornerRadius="14" Padding="20"><Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions><StackPanel Margin="0,0,0,14"><TextBlock Name="PageTitle" Text="Dashboard" FontSize="23" FontWeight="SemiBold"/><TextBlock Name="PageSubtitle" Text="Your local system at a glance." Foreground="#A8A2B3" Margin="0,4,0,0"/></StackPanel><TextBox Name="Output" Grid.Row="1" Background="#0B0B12" Foreground="#E7E1F0" BorderBrush="#342B40" BorderThickness="1" Padding="15" FontFamily="Consolas" FontSize="12" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/></Grid></Border>
  </Grid>
  <DockPanel Grid.Row="2" Margin="2,13,2,0"><TextBlock Text="ORBIT • LOCAL DIAGNOSTICS" Foreground="#777183" FontSize="10"/><TextBlock Name="Status" Text="Ready" Foreground="#B98AE0" FontSize="10" DockPanel.Dock="Right"/></DockPanel>
 </Grid>
</Window>
"@
$reader=New-Object System.Xml.XmlNodeReader $xaml
$window=[Windows.Markup.XamlReader]::Load($reader)
$out=$window.FindName("Output");$title=$window.FindName("PageTitle");$subtitle=$window.FindName("PageSubtitle");$status=$window.FindName("Status")
function Show-Page($t,$s,[scriptblock]$f){$title.Text=$t;$subtitle.Text=$s;$out.Text="Reading local information...";try{$out.Text=& $f;$status.Text="Updated $(Get-Date -Format HH:mm:ss)"}catch{$out.Text="Unable to collect this section: $($_.Exception.Message)";$status.Text="Collection warning"}}
function Show-Dashboard {
 $os=Get-CimInstance Win32_OperatingSystem;$cs=Get-CimInstance Win32_ComputerSystem;$cpu=(Get-CimInstance Win32_Processor|Select-Object -First 1).Name;$d=Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'";$up=(Get-Date)-$os.LastBootUpTime
 return "ORBIT DASHBOARD$NL==================================================$NLDEVICE$NL  $($cs.Manufacturer) $($cs.Model)$NL  $env:COMPUTERNAME$NL$NLWINDOWS$NL  $($os.Caption) | Build $($os.BuildNumber)$NL  Uptime: $([int]$up.TotalDays) days, $($up.Hours) hours$NL$NLPROCESSOR$NL  $cpu$NL$NLMEMORY$NL  $([math]::Round($cs.TotalPhysicalMemory/1GB,1)) GB installed | $([math]::Round($os.FreePhysicalMemory/1MB,2)) GB free$NL$NLSYSTEM DRIVE$NL  $([math]::Round($d.FreeSpace/1GB,1)) GB free of $([math]::Round($d.Size/1GB,1)) GB$NL$NLUse the left panel to explore ORBIT's read-only inspection tools."
}
$window.FindName("DashboardBtn").Add_Click({Show-Page "Dashboard" "Your local system at a glance." {Show-Dashboard}})
$window.FindName("HardwareBtn").Add_Click({Show-Page "Hardware overview" "CPU, memory, motherboard, graphics and drives." {Get-Hardware}})
$window.FindName("NetworkBtn").Add_Click({Show-Page "Network" "Adapters, link status and IP configuration." {Get-Network}})
$window.FindName("DiagnosticsBtn").Add_Click({Show-Page "Diagnostics" "Basic Windows health and platform checks." {Get-Diagnostics}})
$window.FindName("StorageBtn").Add_Click({Show-Page "Storage & disk health" "Volume capacity and supported physical disk status." {Get-Storage}})
$window.FindName("ProcessesBtn").Add_Click({Show-Page "Running processes" "Top 30 processes by memory use." {Get-Processes}})
$window.FindName("StartupBtn").Add_Click({Show-Page "Startup inventory" "Common Run-key entries, read-only." {Get-Startup}})
$window.FindName("EventsBtn").Add_Click({Show-Page "Recent Windows errors" "System event-log errors from the last 24 hours." {Get-Events}})
$window.FindName("BatteryBtn").Add_Click({Show-Page "Battery status" "Battery data where Windows reports a battery." {Get-Battery}})
$window.FindName("ExportBtn").Add_Click({
 try{$folder=Join-Path ([Environment]::GetFolderPath("MyDocuments")) "ORBIT Reports";New-Item -ItemType Directory -Path $folder -Force|Out-Null;$path=Join-Path $folder ("ORBIT-Report-{0}.txt" -f (Get-Date -Format "yyyyMMdd-HHmmss"));Set-Content -LiteralPath $path -Value (Get-FullReport) -Encoding UTF8;Show-Page "Report exported" "Saved to Documents\ORBIT Reports." { "Report saved successfully:$NL$path" }}
 catch{[System.Windows.MessageBox]::Show($_.Exception.Message,"ORBIT export error","OK","Error")|Out-Null}
})
Show-Page "Dashboard" "Your local system at a glance." {Show-Dashboard}
[void]$window.ShowDialog()
