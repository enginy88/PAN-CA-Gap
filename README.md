# PAN-CA-Gap

A bash script that automates the process of identifying and updating missing root CA certificates on Palo Alto Networks firewalls using the [pan-chainguard](https://github.com/PaloAltoNetworks/pan-chainguard) tool.

## Overview

This script compares the root certificates present on your Palo Alto Networks firewall against the latest trusted root certificates from Mozilla, Apple, Chrome and Microsoft CA Certificate Program. It identifies missing certificates and automatically updates them on the firewall. This script acting as a lightweight wrapper around pan-chainguard that uploads only the missing certificates, so you don't end up with having hundreds of certificates in your firewal.

## Features

- Automated download and setup of pan-chainguard toolkit
- Fetches latest trusted root certificates from pan-chainguard-content repository
- Compares firewall certificates against latest certificate store
- Identifies missing root certificates
- Automatically uploads and trusts missing certificates on the firewall
- Comprehensive pre-flight checks and validation
- Colored terminal output for better readability
- Automatic cleanup after execution

## Requirements

### System Requirements
- Unix-like operating system (Linux, macOS, BSD)
- Bash shell (`/usr/bin/env bash`)

### Required Tools
- `curl` - For downloading files from GitHub
- `unzip` - For extracting archives
- `tar` - For handling tarball archives
- `openssl` - For certificate operations
- `python3` - Version 3.9 or higher
- `pip3` - Python package manager

### Python Dependencies
The script automatically installs the following Python packages if not present:
- `aiohttp` - Asynchronous HTTP client/server framework
- `pan-python` - Pan-OS API client library
- `treelib` - Tree data structure library

## Usage

1. Clone or download this repository:
```bash
git clone https://github.com/enginy88/PAN-CA-Gap.git
cd PAN-CA-Gap
```

2. Make the script executable:
```bash
chmod +x PAN-CA-Gap.sh
```

3. Edit the script and configure your firewall credentials:
```bash
PAN_HOST="1.2.3.4"      # Your firewall IP or FQDN
PAN_PORT="443"          # Management port (typically 443)
PAN_USERNAME="admin"    # API User username
PAN_PASSWORD="admin"    # API User password
```

4. Run the script from its original directory:
```bash
./PAN-CA-Gap.sh
```

## What the Script Does

1. **Pre-flight Checks**: Validates all required tools and dependencies
2. **Download pan-chainguard**: Fetches the latest version from GitHub
3. **Download Latest Certificates**: Gets the current trusted root certificate bundle
4. **Fetch Firewall Certificates**: Downloads existing root certificates from your firewall
5. **Compare Certificates**: Identifies missing certificates by comparing SHA256 fingerprints
6. **Update Firewall**: Uploads and trusts the missing root certificates
7. **Cleanup**: Removes temporary files and downloaded tools

## How It Works

1. The script uses SHA256 fingerprints to uniquely identify certificates
2. Existing firewall certificates are downloaded and fingerprinted
3. Latest trusted root certificates are downloaded from Mozilla's program
4. Certificates present in the trusted store but missing from the firewall are identified
5. Missing certificates are formatted and uploaded to the firewall
6. Certificates are automatically marked as trusted

## Security Considerations

**Important Security Notes:**

- The script stores credentials in plain text. Consider cleaning the credentials after use.
- Run this script in a secure environment with appropriate network access controls.

## Troubleshooting

### Common Issues

**Script fails with "Run this script from original location"**
- The script must be executed from its original directory
- Solution: `cd` to the script's directory before running

**Python version error**
- Requires Python 3.9 or higher
- Solution: Upgrade Python using your system's package manager

**Permission denied errors**
- Script may not be executable
- Solution: `chmod +x PAN-CA-Gap.sh`

**Network connectivity issues**
- Ensure internet access for downloading from GitHub
- Ensure network connectivity to the firewall
- Check firewall management interface accessibility

**Authentication failures**
- Verify credentials are correct
- Ensure the user has administrative privileges
- Check if API access is enabled on the firewall

## Dependencies Attribution

This script leverages the following open-source projects:

- [pan-chainguard](https://github.com/PaloAltoNetworks/pan-chainguard) - Palo Alto Networks certificate management toolkit
- [pan-chainguard-content](https://github.com/PaloAltoNetworks/pan-chainguard-content) - Curated trusted root certificate bundles
- [pan-python](https://github.com/kevinsteves/pan-python) - Pan-OS API Python library

## Contributing

Contributions, issues, and feature requests are welcome!
