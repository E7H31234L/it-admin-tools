# Configuration for AD File Share Creation Script
# Edit these values according to your environment

# Active Directory Configuration
$ADDomain = "auth.your_domain.local"
$ADGroupsOU = "OU=Groups,OU=YOUR_DOMAIN,DC=auth,DC=your_domain,DC=local"

# Default File Server Configuration
$DefaultFileServer = "fileserver.yourdomain.local"
$DefaultBasePath = "\apps\"

# Logging Configuration
$LogBasePath = "C:\Logs\IT-Admin-Tools"

# Security Configuration
$MinPasswordLength = 12
$RequireComplexPassword = $true

# Add your environment-specific values below:
# $SharedDrivePrefix = "department"
# $DefaultOwner = "service-account"