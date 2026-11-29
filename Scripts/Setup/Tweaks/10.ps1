# Use this to find the header in the SAME directory
. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Definition) "Header.ps1")

$ControlSet = "SYSTEM\CurrentControlSet"
if (-not (Test-Path "HKLM:\$ControlSet")) {
    $ControlSet = "SYSTEM\ControlSet001"
}

if( Should-Apply 'DisableTelemetry' ) {
    Write-Host "Nuking Windows 10 Telemetry and Data Collection..."
    
    # Standard Policy keys
    Apply-SystemTweak "SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 0 "DWord"
    Apply-SystemTweak "SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" "AllowTelemetry" 0 "DWord"
    
    # Disable the Telemetry service (Connected User Experiences and Telemetry)
    # This is the "DiagTrack" service.
    Apply-SystemTweak "$ControlSet\Services\DiagTrack" "Start" 4 "DWord"
    Apply-SystemTweak "$ControlSet\Services\dmwappushservice" "Start" 4 "DWord"

    # Block the "Tailored Experiences" (Microsoft's personalized ads/tips)
    Apply-SystemTweak "SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableWindowsConsumerFeatures" 1 "DWord"

    # Stop the physical loggers from writing to disk
    $loggers = @("AutoLogger-Diagtrack-Listener", "ContextExplorerLog", "AppModelLog")
    foreach ($logger in $loggers) {
        Apply-SystemTweak "$ControlSet\Control\WMI\Autologger\$logger" "Start" 0 "DWord"
    }
}

if( Should-Apply 'DisableSilentApps' ) {
    Write-Host "Preventing Windows 10 from auto-installing suggested apps..."
    
    # Per-user values (HKCU): Apply-UserTweak writes the current user and the Default user profile
    $path = "SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    Apply-UserTweak $path "SilentInstalledAppsEnabled" 0 "DWord"
    Apply-UserTweak $path "PreInstalledAppsEnabled" 0 "DWord"
    Apply-UserTweak $path "OemPreInstalledAppsEnabled" 0 "DWord"
    Apply-UserTweak $path "SystemPaneSuggestionsEnabled" 0 "DWord"
}

if( Should-Apply 'DisableAppraiser' ) {
    Get-ScheduledTask -TaskName "Microsoft Compatibility Appraiser" -TaskPath "\Microsoft\Windows\Application Experience\" -ErrorAction SilentlyContinue | Disable-ScheduledTask -ErrorAction SilentlyContinue | Out-Null
}