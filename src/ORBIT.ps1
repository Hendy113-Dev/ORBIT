# ORBIT - read-only Windows system dashboard
# Requires Windows PowerShell 5.1+ and Windows 10/11.
# This application reads system information; it does not modify device identifiers.

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ORBIT | System Management" Height="690" Width="1040"
        MinHeight="600" MinWidth="900" WindowStartupLocation="CenterScreen"
        Background="#090A10" Foreground="#F4F1FA" FontFamily="Segoe UI">
  <Window.Resources>
    <SolidColorBrush x:Key="Panel" Color="#171722"/>
    <SolidColorBrush x:Key="Purple" Color="#C16BFF"/>
    <Style TargetType="Button">
      <Setter Property="Background" Value="#242033"/>
      <Setter Property="Foreground" Value="#F4F1FA"/>
      <Setter Property="BorderBrush" Value="#49345F"/>
      <Setter Property="Padding" Value="14,10"/>
      <Setter Property="Margin" Value="0,0,0,9"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/>
    </Style>
    <Style TargetType="TextBlock">
      <Setter Property="Foreground" Value="#EDEAF5"/>
    </Style>
  </Window.Resources>
  <Grid Margin="22">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>
    <DockPanel Grid.Row="0" Margin="0,0,0,20">
      <StackPanel>
        <TextBlock Text="ORBIT" FontSize="29" FontWeight="Bold" Foreground="#D49AFF"/>
        <TextBlock Text="SYSTEM MANAGEMENT SUITE" FontSize="10" Foreground="#9691A5" />
      </StackPanel>
      <Border DockPanel.Dock="Right" Background="#183629" CornerRadius="12" Padding="12,7" VerticalAlignment="Center">
        <TextBlock Text="●  LOCAL SYSTEM" Foreground="#8DE0B2" FontSize="11" FontWeight="SemiBold"/>
      </Border>
    </DockPanel>
    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions><ColumnDefinition Width="225"/><ColumnDefinition Width="18"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
      <Border Grid.Column="0" Background="#12121B" CornerRadius="14" Padding="14">
        <StackPanel>
          <TextBlock Text="WORKSPACE" Foreground="#8F899F" FontSize="10" Margin="2,0,0,14"/>
          <Button Name="OverviewBtn" Content="  ◈   Hardware overview"/>
          <Button Name="NetworkBtn" Content="  ◉   Network information"/>
          <Button Name="HealthBtn" Content="  ✓   System diagnostics"/>
          <Button Name="ExportBtn" Content="  ↓   Export system report"/>
          <Separator Margin="0,12,0,12" Background="#373141"/>
          <TextBlock Text="ABOUT ORBIT" Foreground="#8F899F" FontSize="10" Margin="2,0,0,8"/>
          <TextBlock Text="Read-only system inspection. No device identifiers are changed." TextWrapping="Wrap" Foreground="#AAA4B5" FontSize="12"/>
        </StackPanel>
      </Border>
      <Border Grid.Column="2" Background="#12121B" CornerRadius="14" Padding="20">
        <Grid>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
          <StackPanel Grid.Row="0" Margin="0,0,0,14">
            <TextBlock Name="PageTitle" Text="Hardware overview" FontSize="22" FontWeight="SemiBold"/>
            <TextBlock Name="PageSubtitle" Text="A local snapshot of your Windows device." Foreground="#A8A2B3" Margin="0,4,0,0"/>
          </StackPanel>
          <TextBox Name="Output" Grid.Row="1" Background="#0B0B12" Foreground="#E7E1F0"
                   BorderBrush="#342B40" BorderThickness="1" Padding="14" FontFamily="Consolas"
                   FontSize="12" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
                   HorizontalScrollBarVisibility="Auto"/>
        </Grid>
      </Border>
    </Grid>
    <DockPanel Grid.Row="2" Margin="2,14,2,0">
      <TextBlock Text="ORBIT  •  VERSION 0.1.0" Foreground="#777183" FontSize="10"/>
      <TextBlock Name="Status" Text="Ready" Foreground="#B98AE0" FontSize="10" DockPanel.Dock="Right"/>
    </DockPanel>
  </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$Output = $window.FindName("Output")
$PageTitle = $window.FindName("PageTitle")
$PageSubtitle = $window.FindName("PageSubtitle")
$Status = $window.FindName("Status")

function Get-OrbitHardware {
    $os = Get-CimInstance Win32_OperatingSystem
    $cs = Get-CimInstance Win32_ComputerSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $bios = Get-CimInstance Win32_BIOS
    $board = Get-CimInstance Win32_BaseBoard | Select-Object -First 1
    $ram = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    $gpus = Get-CimInstance Win32_VideoController | ForEach-Object { "  - $($_.Name)" }
    $disks = Get-CimInstance Win32_DiskDrive | ForEach-Object {
        "  - $($_.Model) | $([math]::Round($_.Size / 1GB, 1)) GB"
    }
@"
DEVICE
  Computer name : $env:COMPUTERNAME
  Manufacturer  : $($cs.Manufacturer)
  Model         : $($cs.Model)

WINDOWS
  Edition       : $($os.Caption)
  Version       : $($os.Version)
  Build         : $($os.BuildNumber)
  Architecture  : $($os.OSArchitecture)

PROCESSOR
  Name          : $($cpu.Name)
  Cores         : $($cpu.NumberOfCores)
  Logical CPUs  : $($cpu.NumberOfLogicalProcessors)

MEMORY
  Installed RAM : $ram GB

MOTHERBOARD / BIOS
  Board         : $($board.Manufacturer) $($board.Product)
  BIOS vendor   : $($bios.Manufacturer)
  BIOS version  : $($bios.SMBIOSBIOSVersion)
  BIOS date     : $($bios.ReleaseDate)

GRAPHICS
$($gpus -join "`r`n")

PHYSICAL DRIVES
$($disks -join "`r`n")

Note: Serial numbers and unique device identifiers are intentionally not collected.
"@
}

function Get-OrbitNetwork {
    $adapters = Get-NetAdapter -ErrorAction SilentlyContinue | ForEach-Object {
        "  - $($_.Name) | $($_.InterfaceDescription) | Status: $($_.Status) | Link: $($_.LinkSpeed)"
    }
    $ip = Get-NetIPConfiguration -ErrorAction SilentlyContinue | ForEach-Object {
        $v4 = ($_.IPv4Address | ForEach-Object IPAddress) -join ", "
        if ($v4) { "  - $($_.InterfaceAlias): $v4" }
    }
@"
NETWORK ADAPTERS
$($adapters -join "`r`n")

IP CONFIGURATION
$($ip -join "`r`n")

No network identifiers are modified or randomized.
"@
}

function Get-OrbitDiagnostics {
    $os = Get-CimInstance Win32_OperatingSystem
    $free = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    $uptime = (Get-Date) - $os.LastBootUpTime
    $secureBoot = try { Confirm-SecureBootUEFI } catch { "Not available (legacy BIOS or permission/platform limitation)" }
    $tpm = try {
        $t = Get-Tpm
        "Present: $($t.TpmPresent); Ready: $($t.TpmReady); Enabled: $($t.TpmEnabled)"
    } catch { "TPM status unavailable: $($_.Exception.Message)" }
@"
BASIC SYSTEM CHECKS
  PowerShell       : $($PSVersionTable.PSVersion)
  Windows uptime   : $([int]$uptime.TotalDays) days, $($uptime.Hours) hours
  Free physical RAM: $free GB
  Secure Boot      : $secureBoot
  TPM              : $tpm

NOTES
  These are informational checks, not a full security audit.
  No firmware, TPM, disk, network, or anti-cheat settings are changed.
"@
}

function Set-OrbitPage($title, $subtitle, $content) {
    $PageTitle.Text = $title
    $PageSubtitle.Text = $subtitle
    $Output.Text = $content
    $Status.Text = "Updated: $(Get-Date -Format 'HH:mm:ss')"
}

$window.FindName("OverviewBtn").Add_Click({
    Set-OrbitPage "Hardware overview" "A local snapshot of your Windows device." (Get-OrbitHardware)
})
$window.FindName("NetworkBtn").Add_Click({
    Set-OrbitPage "Network information" "Network adapters and IP configuration." (Get-OrbitNetwork)
})
$window.FindName("HealthBtn").Add_Click({
    Set-OrbitPage "System diagnostics" "Basic Windows health and platform checks." (Get-OrbitDiagnostics)
})
$window.FindName("ExportBtn").Add_Click({
    try {
        $folder = Join-Path ([Environment]::GetFolderPath("MyDocuments")) "ORBIT Reports"
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        $report = @"
ORBIT SYSTEM REPORT
Generated: $(Get-Date)

$(Get-OrbitHardware)

$(Get-OrbitNetwork)

$(Get-OrbitDiagnostics)
"@
        $path = Join-Path $folder ("ORBIT-Report-{0}.txt" -f (Get-Date -Format "yyyyMMdd-HHmmss"))
        Set-Content -LiteralPath $path -Value $report -Encoding UTF8
        Set-OrbitPage "Report exported" "Your report has been saved to DocumentsORBIT Reports." "Saved successfully:`r`n$path"
    } catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, "ORBIT export error", "OK", "Error") | Out-Null
    }
})

Set-OrbitPage "Hardware overview" "A local snapshot of your Windows device." (Get-OrbitHardware)
[void]$window.ShowDialog()
