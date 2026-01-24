# Configuration for Printer Installation Script
# Edit these values according to your environment

# Excel Workbook Configuration
$DefaultWorkbookPath = "\\fileserver\IT\Printers\PrinterInventory.xlsx"
$RefPoolSheetName = "RefPool"
$PrintDriverMapSheetName = "PrintDriverMap"

# Logging Configuration
$LogBasePath = "C:\Logs\IT-Admin-Tools"

# Printer Installation Configuration
$DefaultPrinterNamePrefix = "Office"
$InstallationDelaySeconds = 8

# Security Configuration
$AllowSSLCertBypass = $true
$TrustedPrinterRanges = @("192.168.1.0/24", "10.0.0.0/8")

# Network Configuration
$TimeoutSeconds = 30
$RetryAttempts = 3

# Add your environment-specific values below:
# $DefaultSharedPath = "\\printserver\drivers"
# $PrinterOU = "OU=Printers,DC=yourdomain,DC=local"