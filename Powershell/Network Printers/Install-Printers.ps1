#================================================================================
# Script: Install-Printers.ps1
# Purpose: Automated printer installation using Excel inventory and web scraping
# Author: IT Admin Tools
# Version: 2.0
# Date: 2024-01-24
# Usage: .\Install-Printers.ps1
# Dependencies: ImportExcel module, printer-config.ps1
# Security Notes: Requires admin privileges for printer installation
#================================================================================

# Set Execution Policy
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force

# Import configuration
$ConfigPath = Join-Path $PSScriptRoot "printer-config.ps1"
if (Test-Path $ConfigPath) {
    . $ConfigPath
} else {
    Write-Warning "Configuration file not found. Using default values."
    $LogBasePath = "C:\Logs\IT-Admin-Tools"
    $DefaultWorkbookPath = "\\fileserver\IT\Printers\PrinterInventory.xlsx"
    $RefPoolSheetName = "RefPool"
    $PrintDriverMapSheetName = "PrintDriverMap"
}

# Create log directory if it doesn't exist
if (!(Test-Path $LogBasePath)) {
    New-Item -ItemType Directory -Path $LogBasePath -Force | Out-Null
}

# Define logging path with timestamp
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$logPath = Join-Path $LogBasePath "PrinterInstall_$timestamp.txt"
Start-Transcript -Path $logPath

# Input validation functions
function Test-ValidIPAddress {
    param([string]$IP)
    $pattern = '^(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$'
    return $IP -match $pattern
}

function Test-ValidFilePath {
    param([string]$Path)
    try {
        Test-Path $Path -PathType Leaf
        return $true
    }
    catch {
        return $false
    }
}

# Path to the Excel workbook with default and validation
$defaultPath = $DefaultWorkbookPath
$workbookPath = Read-Host "Enter path to Excel workbook [$defaultPath]"
if ([string]::IsNullOrWhiteSpace($workbookPath)) {
    $workbookPath = $defaultPath
}

if (!(Test-ValidFilePath $workbookPath)) {
    Write-Error "Invalid workbook path: $workbookPath"
    Stop-Transcript
    exit 1
}

Write-Output "Using workbook: $workbookPath" | Out-File -Append -FilePath $logPath

# Import ImportExcel module with error handling
try {
    Import-Module ImportExcel -ErrorAction Stop
}
catch {
    Write-Error "Failed to import ImportExcel module. Please install it with: Install-Module -Name ImportExcel"
    Stop-Transcript
    exit 1
}

# Read RefPool and PrintDriverMap from Excel with error handling
try {
    $refPool = Import-Excel -Path $workbookPath -WorksheetName $RefPoolSheetName -ErrorAction Stop
    $printDriverMap = Import-Excel -Path $workbookPath -WorksheetName $PrintDriverMapSheetName -ErrorAction Stop
    Write-Host "Successfully loaded Excel data from workbook."
}
catch {
    Write-Error "Failed to load Excel data. Error: $($_.Exception.Message)"
    Stop-Transcript
    exit 1
}

# Define regular expression patterns for HTML elements (Printer Names)
$TR_TB_ELEMENT = '<tr>\s*<td>Name:<\/td>\s*<td>(.*?)<\/td>\s*<\/tr>'
$CLASS_DN_ELEMENT = '<p class="device-name" id="P1">(.*?)<\/p>'
$TITLE_ELEMENT = '<title>(.*?)<\/title>'

# Display the list of installed printers
Write-Host "Here's a list of printers that are currently installed!"
Get-Printer | Select-Object Name, PortName, DriverName | Format-Table -AutoSize

# Prompt user for IPs with validation
do {
    $inputIPs = Read-Host "Enter printer IPs (separated by commas)"
    $printerIPs = @($inputIPs.Split(',').ForEach({$_.Trim()}))
    
    $invalidIPs = @()
    foreach ($ip in $printerIPs) {
        if (!(Test-ValidIPAddress $ip)) {
            $invalidIPs += $ip
        }
    }
    
    if ($invalidIPs.Count -gt 0) {
        Write-Error "Invalid IP addresses detected: $($invalidIPs -join ', ')"
        Write-Host "Please enter valid IPv4 addresses."
    }
} until ($invalidIPs.Count -eq 0)

Write-Output "User input IPs: $($printerIPs -join ', ')" | Out-File -Append -FilePath $logPath

# SSL/TLS certificate handling with security consideration
if ($AllowSSLCertBypass) {
    Write-Warning "SSL certificate verification is disabled for printer communication."
    Add-Type @"
        using System.Net;
        using System.Security.Cryptography.X509Certificates;
        public class TrustAllCertsPolicy : ICertificatePolicy {
            public bool CheckValidationResult(
                ServicePoint srvPoint, X509Certificate certificate,
                WebRequest request, int certificateProblem) {
                return true;
            }
        }
"@
    [System.Net.ServicePointManager]::CertificatePolicy = New-Object TrustAllCertsPolicy
}

# Process printers based on IPs with enhanced error handling
$outputArray = foreach ($ip in $printerIPs) {
    Write-Host "Processing printer at IP: $ip"
    $webRequest = $null
    $attempts = 0
    
    while ($attempts -lt $RetryAttempts -and !$webRequest) {
        try {
            $url = "https://$ip"
            $webRequest = Invoke-WebRequest -Uri $url -TimeoutSec $TimeoutSeconds -ErrorAction Stop
            
            if ($webRequest) {
                Write-Host "Successfully connected to printer at $ip"
            }
        }
        catch {
            Write-Warning "Attempt $($attempts + 1) failed for $ip`: $($_.Exception.Message)"
            
            # If the initial request fails, try additional paths
            $additionalPaths = @("/main.html", "/printer.html", "/admin.html")
            
            foreach ($path in $additionalPaths) {
                try {
                    $urlWithAdditionalPath = "https://$ip$path"
                    $webRequest = Invoke-WebRequest -Uri $urlWithAdditionalPath -TimeoutSec $TimeoutSeconds -ErrorAction Stop
                    
                    if ($webRequest) {
                        Write-Host "Successfully connected to printer at $ip$path"
                        break
                    }
                }
                catch {
                    Write-Warning "Failed to connect to $urlWithAdditionalPath`: $($_.Exception.Message)"
                }
            }
        }
        
        $attempts++
        if ($attempts -lt $RetryAttempts -and !$webRequest) {
            Start-Sleep -Seconds 2
        }
    }

    if (!$webRequest) {
        Write-Error "Unable to reach printer at IP $ip after $RetryAttempts attempts. Skipping."
        continue
    }

    $htmlContent = $webRequest.Content

    # Combined regular expression patterns
    $combinedPattern = "$TR_TB_ELEMENT|$CLASS_DN_ELEMENT|$TITLE_ELEMENT"

    # Search for all patterns in the HTML content
    $allMatches = $htmlContent | Select-String -Pattern $combinedPattern -AllMatches

# Iterate over all matches
foreach ($match in $allMatches.Matches) {
    $driverMapping = $printDriverMap | Where-Object { $_.ExpectedOutput -eq $match.Groups[1].Value }

    if ($driverMapping) {
        # Search for the corresponding entry in "RefPool" worksheet
        $refPoolEntry = $refPool | Where-Object { $_.PossibleIPs -eq $ip }

        if ($refPoolEntry) {
            [PSCustomObject]@{
                "IP"         = $ip
                "DriverName" = $driverMapping.DriverName
                "DriverPath" = $driverMapping.DriverPath
                "DisplayName"= $driverMapping.DisplayName
                "RoomNumber" = $refPoolEntry.RoomNumber
            }
        }
    }
}
}

# Install printers 
foreach ($printerInfo in $outputArray) {
    $driverName = $printerInfo.DriverName
    $driverPath = $printerInfo.DriverPath
    $displayName = $printerInfo.DisplayName
    $roomNumber = $printerInfo.RoomNumber

    # Combine DisplayName and RoomNumber for the new printer name
    $newPrinterName = "$displayName $roomNumber"

    try {
        Write-Host "Installing driver: $driverName"
        $driverResult = pnputil /add-driver $driverPath
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Driver installation returned non-zero exit code: $LASTEXITCODE"
        }
        
        Write-Host "Adding printer driver: $driverName"
        Add-PrinterDriver -Name $driverName -ErrorAction Stop
        
        Write-Host "Creating printer port: $($printerInfo.IP)"
        Add-PrinterPort -name $printerInfo.IP -PrinterHostAddress $printerInfo.IP -ErrorAction Stop
        
        Write-Host "Installing printer: $newPrinterName"
        Add-Printer -drivername $driverName -name $newPrinterName -portname $printerInfo.IP -ErrorAction Stop
        
        Write-Host "Successfully installed printer: $newPrinterName"
    }
    catch {
        Write-Error "Failed to install printer $newPrinterName. Error: $($_.Exception.Message)"
    }
}

# Display the updated list of installed printers
Write-Host "Here's the updated list of installed printers!"
Get-Printer | Select-Object Name, PortName, DriverName | Format-Table -AutoSize
Write-Host ""

# Prompt user for uninstallation
$uninstallChoice = Read-Host "Do you want to uninstall printers? (Y/N)"
if ($uninstallChoice -eq 'Y' -or $uninstallChoice -eq 'y') {
    # Prompt user for printer IPs to uninstall
    $printersToUninstall = @(Read-Host "Enter printer IPs to uninstall (separated by commas)").Split(',')

    foreach ($ip in $printersToUninstall) {
        $ip = $ip.Trim()
        
        if (!(Test-ValidIPAddress $ip)) {
            Write-Warning "Invalid IP address for uninstallation: $ip. Skipping."
            continue
        }
        
        # Get the current printer name and port based on the provided IP
        $printer = Get-Printer | Where-Object { $_.PortName -eq $ip }

        if ($null -ne $printer) {
            $printerName = $printer.Name
            $portName = $printer.PortName
            
            try {
                Write-Host "Removing printer: $printerName"
                Remove-Printer -Name $printerName -ErrorAction Stop
                Start-Sleep -Seconds $InstallationDelaySeconds
                
                Write-Host "Removing printer port: $portName"
                Remove-PrinterPort -Name $portName -ErrorAction Stop
                Start-Sleep -Seconds $InstallationDelaySeconds
                
                Write-Host "Successfully uninstalled printer $printerName and its port $portName."
            }
            catch {
                Write-Error "Failed to uninstall printer $printerName. Error: $($_.Exception.Message)"
            }
        }
        else {
            Write-Warning "No printer found for IP $ip. Skipping uninstallation."
        }
    }
}
else {
    Write-Host "Printers Installed Successfully!"
}

# Stop transcript
Stop-Transcript
