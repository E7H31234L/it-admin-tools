#================================================================================
# Script: create-ad-fileshare.ps1
# Purpose: Create AD security groups and file shares with proper permissions
# Author: IT Admin Tools
# Version: 2.0
# Date: 2024-01-24
# Usage: .\create-ad-fileshare.ps1
# Dependencies: ActiveDirectory module, config.ps1
# Security Notes: Requires AD admin privileges
#================================================================================

# Set execution policy
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force

# Import configuration
$ConfigPath = Join-Path $PSScriptRoot "config.ps1"
if (Test-Path $ConfigPath) {
    . $ConfigPath
} else {
    Write-Warning "Configuration file not found. Using default values."
    $ADGroupsOU = "OU=Groups,OU=YOUR_DOMAIN,DC=auth,DC=your_domain,DC=local"
    $LogBasePath = "C:\Logs\IT-Admin-Tools"
}

# Create log directory if it doesn't exist
if (!(Test-Path $LogBasePath)) {
    New-Item -ItemType Directory -Path $LogBasePath -Force | Out-Null
}

# Start logging with timestamp
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$logFilePath = Join-Path $LogBasePath "ADFileShare_$timestamp.txt"
Start-Transcript -Path $logFilePath -Append

# Input validation functions
function Test-ValidShareName {
    param([string]$Name)
    if ($Name -match '[<>:"/\\|?*]' -or $Name.Length -gt 80 -or $Name -match '^\s*$') {
        return $false
    }
    return $true
}

function Test-ValidUserName {
    param([string]$UserName)
    if ($UserName -match '[<>:"/\\|?*;\+\=\,\[\]]' -or $UserName -match '^\s*$') {
        return $false
    }
    return $true
}

# Prompt admin for information with validation
do {
    $sharedrive = Read-Host -Prompt "Enter Share Drive Folder Name"
    if (!(Test-ValidShareName $sharedrive)) {
        Write-Error "Invalid share name. Avoid special characters: < > : \" / \ | ? * and keep under 80 characters."
    }
} until (Test-ValidShareName $sharedrive)

do {
    $sharedriveowner = Read-Host -Prompt "Enter Owner Name"
    if (!(Test-ValidUserName $sharedriveowner)) {
        Write-Error "Invalid owner name. Avoid special characters."
    }
} until (Test-ValidUserName $sharedriveowner)

$descriptionfornotes = Read-Host -Prompt "Enter Descriptive notes for AD Security group description field"

# Display and confirm OU path
Write-Host "Using AD Groups OU: $ADGroupsOU"
$confirm = Read-Host -Prompt "Press Enter to accept or type new OU path"
if ($confirm) {
    $ADGroupsOU = $confirm
}

# Prompt admin for credentials
$cred = Get-Credential -Message "Enter Credentials for AD Operations"

# Prompts for Server Name and Folder Path Prefix with defaults
$defaultServer = if ($DefaultFileServer) { $DefaultFileServer } else { "fileserver" }
$computerName = Read-Host -Prompt "Enter Share Drive Server Name for PSSession [$defaultServer]"
if ([string]::IsNullOrWhiteSpace($computerName)) {
    $computerName = $defaultServer
}

$defaultPrefix = if ($DefaultBasePath) { $DefaultBasePath } else { "\apps\" }
$folderPathPrefix = Read-Host -Prompt "Enter Folder Path Prefix [$defaultPrefix]"
if ([string]::IsNullOrWhiteSpace($folderPathPrefix)) {
    $folderPathPrefix = $defaultPrefix
}

# Validate server connectivity
if (!(Test-Connection -ComputerName $computerName -Count 1 -Quiet)) {
    Write-Error "Cannot connect to server $computerName. Please verify server name and network connectivity."
    Stop-Transcript
    exit 1
}

# Define naming conventions and paths
$Splat = @{
    share_ro = "$sharedrive-ro"
    share_rw = "$sharedrive-rw"
}

$idescriptionname = "Owner: $sharedriveowner"

# Create AD security groups and set properties with error handling
foreach ($group in $Splat.Values) {
    try {
        Write-Host "Creating AD group: $group"
        $groupPath = Join-Path $ADGroupsOU $group
        New-ADGroup -Name $group -GroupCategory Security -Path $groupPath -GroupScope Global -Description $idescriptionname -Credential $cred -ErrorAction Stop
        
        # Set managed by and description
        $ownerUser = Get-AdUser -Filter "Name -eq '$sharedriveowner'" -ErrorAction Stop
        Set-ADGroup $group -ManagedBy $ownerUser -Replace @{info = $descriptionfornotes} -Credential $cred -ErrorAction Stop
        
        Write-Host "Successfully created and configured group: $group"
    }
    catch {
        Write-Error "Failed to create or configure group $group. Error: $($_.Exception.Message)"
        Stop-Transcript
        exit 1
    }
}

# Create a PSSession with error handling
try {
    Write-Host "Establishing PowerShell session to $computerName"
    $s = New-PSSession -ComputerName $computerName -ErrorAction Stop
}
catch {
    Write-Error "Failed to create PowerShell session to $computerName. Error: $($_.Exception.Message)"
    Stop-Transcript
    exit 1
}

# Invoke command within the PSSession with comprehensive error handling
try {
    Write-Host "Configuring file permissions on remote server..."
    $result = Invoke-Command -Session $s -ScriptBlock {
        param($folderPathPrefix, $sharedrive, $Splat)
        
        # Construct full folder path
        $folderPath = Join-Path $folderPathPrefix $sharedrive
        
        # Verify folder exists
        if (!(Test-Path $folderPath)) {
            Write-Error "Folder path does not exist: $folderPath"
            return $false
        }
        
        # Get current ACL
        $acl = Get-Acl $folderPath
        
        # Apply read-only rule to share_ro group
        $readRule = New-Object System.Security.AccessControl.FileSystemAccessRule($Splat.share_ro, "ReadAndExecute", "ContainerInherit,ObjectInherit", "None", "Allow")
        $acl.AddAccessRule($readRule)
        
        # Apply read and write rule to share_rw group
        $readWriteRule = New-Object System.Security.AccessControl.FileSystemAccessRule($Splat.share_rw, "Modify", "ContainerInherit,ObjectInherit", "None", "Allow")
        $acl.AddAccessRule($readWriteRule)
        
        # Apply the updated ACL
        Set-Acl -Path $folderPath -AclObject $acl
        
        Write-Host "Successfully applied permissions to $folderPath"
        return $true
    } -ArgumentList $folderPathPrefix, $sharedrive, $Splat -ErrorAction Stop
    
    if ($result) {
        Write-Host "File permissions configured successfully."
    } else {
        Write-Error "Failed to configure file permissions."
        Stop-Transcript
        exit 1
    }
}
catch {
    Write-Error "Failed to configure file permissions. Error: $($_.Exception.Message)"
}
finally {
    # Clean up PSSession
    if ($s) {
        Remove-PSSession -Session $s -ErrorAction SilentlyContinue
    }
}

Write-Host "AD group and file share creation completed successfully!"
Write-Host "Log file: $logFilePath"

# Stop logging
Stop-Transcript
