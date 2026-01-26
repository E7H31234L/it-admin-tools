# IT-Admin-Tools

A comprehensive collection of automation scripts for IT administration, desktop support, and system management tasks. This repository includes both Bash and PowerShell scripts designed to streamline common administrative workflows.

Project Board: https://github.com/users/E7H31234L/projects/4

## 📁 Repository Structure

```
IT-Admin-Tools/
├── BASH - Shell Script/
│   ├── Macintosh Docking Stations/
│   │   └── multi-docking.sh          # macOS network configuration based on docking
│   └── WIFI /
│       └── connect-wifi.sh            # Interactive Wi-Fi connection manager
├── Powershell/
│   ├── Active Directory /
│   │   └── create-ad-fileshare.ps1   # AD group and file share creation
│   ├── Network Printers/
│   │   └── Install-Printers.ps1      # Automated printer installation
│   ├── config.ps1                     # Configuration for AD scripts
│   └── printer-config.ps1             # Configuration for printer scripts
├── .github/workflows/
│   └── quality-check.yml              # CI/CD pipeline
└── .pre-commit-config.yaml            # Pre-commit hooks
```

## 🚀 Quick Start

### Prerequisites

#### For Bash Scripts (Linux/macOS)
- Bash 4.0+
- networksetup (macOS) or nmcli (Linux)
- sudo access for system configuration

#### For PowerShell Scripts (Windows)
- PowerShell 5.1+ or PowerShell Core 7+
- Active Directory module (for AD scripts)
- ImportExcel module (for printer scripts)
- Administrator privileges

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/E7H31234L/IT-Admin-Tools.git
   cd IT-Admin-Tools
   ```

2. **Set up pre-commit hooks (optional but recommended):**
   ```bash
   pip install pre-commit
   pre-commit install
   ```

3. **Configure PowerShell modules (Windows only):**
   ```powershell
   Install-Module -Name ImportExcel -Force
   Install-Module -Name PSScriptAnalyzer -Force
   ```

## 📚 Script Documentation

### Bash Scripts

#### `multi-docking.sh`
**Purpose:** Automatically configures network settings based on connected docking station MAC address.

**Features:**
- Detects docking station by MAC address
- Switches to predefined network locations
- Configures IP, subnet, gateway, and DNS
- Falls back to Automatic location when no dock detected

**Usage:**
```bash
./"BASH - Shell Script/Macintosh Docking Stations/multi-docking.sh"
```

**Configuration:**
Edit the MAC addresses and network settings in the script header:
```bash
# Update these values for your environment
mac_address=("8c:ec:4b:12:91:41" "64:4b:f0:33:14:e0")  # Add your MAC addresses
city1_ip="192.168.1.10"                               # Configure IP settings
```

#### `connect-wifi.sh`
**Purpose:** Interactive Wi-Fi network connection manager with validation.

**Features:**
- Lists available Wi-Fi networks
- Input validation for network selection
- Error handling and status feedback
- NetworkManager integration

**Usage:**
```bash
./"BASH - Shell Script/WIFI /connect-wifi.sh"
```

### PowerShell Scripts

#### `create-ad-fileshare.ps1`
**Purpose:** Creates Active Directory security groups and configures file share permissions.

**Features:**
- Creates read-only (-ro) and read-write (-rw) security groups
- Sets group ownership and descriptions
- Configures file system permissions
- Comprehensive error handling and logging
- Configuration file support

**Usage:**
```powershell
.\Powershell\ "Active Directory /create-ad-fileshare.ps1"
```

**Configuration:**
Edit `Powershell/config.ps1` for your environment:
```powershell
$ADDomain = "auth.your_domain.local"
$ADGroupsOU = "OU=Groups,OU=YOUR_DOMAIN,DC=auth,DC=your_domain,DC=local"
$DefaultFileServer = "fileserver.yourdomain.local"
```

#### `Install-Printers.ps1`
**Purpose:** Automated printer installation using Excel inventory and web scraping.

**Features:**
- Reads printer inventory from Excel workbook
- Discovers printer models via web scraping
- Installs appropriate drivers and creates printer objects
- SSL certificate handling for HTTPS printer admin pages
- Batch installation and uninstallation

**Usage:**
```powershell
.\Powershell\ "Network Printers/Install-Printers.ps1"
```

**Requirements:**
- Excel workbook with `RefPool` and `PrintDriverMap` worksheets
- Network connectivity to printer admin interfaces
- Administrator privileges

## 🔧 Configuration

### Environment-Specific Settings

All scripts support configuration through external files:

1. **Bash Scripts:** Edit variables directly in script headers
2. **PowerShell Scripts:** Use `.ps1` configuration files
3. **Security:** Update hardcoded paths and credentials for your environment

### Security Considerations

- All scripts require appropriate privileges (sudo/administrator)
- Review and test in non-production environments first
- Store sensitive configuration securely
- Enable audit logging for production use

## 🛡️ Security Features

### Implemented
- Input validation and sanitization
- Error handling without information disclosure
- Secure temporary file handling
- Comprehensive logging and audit trails
- SSL/TLS certificate handling options

### Recommendations
- Use principle of least privilege
- Implement multi-factor authentication for admin accounts
- Regularly review and rotate credentials
- Enable script execution policies appropriately
- Monitor script execution logs

## 🧪 Testing

### Local Testing
```bash
# Bash script syntax check
bash -n "script name.sh"

# PowerShell script analysis
Invoke-ScriptAnalyzer -Path "script.ps1"
```

### CI/CD Pipeline
The repository includes automated quality checks:
- ShellCheck analysis for Bash scripts
- PSScriptAnalyzer for PowerShell scripts
- Security vulnerability scanning
- Pre-commit hook validation

## 📝 Logging

### Log Locations
- **Bash Scripts:** Standard output and error streams
- **PowerShell Scripts:** `C:\Logs\IT-Admin-Tools\` (configurable)
- **CI/CD:** GitHub Actions logs

### Log Formats
All logs include:
- Timestamp
- Script name and version
- User context
- Action performed
- Success/failure status
- Error details (if applicable)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and quality checks
5. Submit a pull request

### Code Standards
- Follow existing script patterns
- Include comprehensive headers and documentation
- Add input validation and error handling
- Update configuration files as needed
- Test across target platforms

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

### Troubleshooting
1. Check script execution logs
2. Verify prerequisites are met
3. Test with reduced privileges first
4. Review configuration settings
5. Check system permissions

### Common Issues
- **Permission Denied:** Ensure script has execute permissions and user has necessary privileges
- **Module Not Found:** Install required PowerShell modules
- **Network Timeout:** Verify connectivity and firewall settings
- **Invalid Configuration:** Check environment-specific settings

## 📈 Version History

### v2.0 (2024-01-24)
- Major security improvements and input validation
- Configuration file support
- Enhanced error handling and logging
- CI/CD pipeline integration
- Comprehensive documentation

### v1.0 (Initial)
- Basic script functionality
- Manual configuration only
- Limited error handling

---

**Note:** Always test scripts in a non-production environment before deployment to production systems.
