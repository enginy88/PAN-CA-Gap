#!/usr/bin/env bash

# AUTHOR: Engin YUCE <enginy88@gmail.com>
# DESCRIPTION: This script automates the process of updating root CA certificates on a Palo Alto Networks firewall using the pan-chainguard tool.
# VERSION: 1.0
# LICENSE: Copyright 2025 Engin YUCE. Licensed under the Apache License, Version 2.0.

PAN_HOST="1.2.3.4"
PAN_PORT="443"
PAN_USERNAME="admin"
PAN_PASSWORD="admin"

# BELOW THIS LINE, THERE BE DRAGONS!

# Terminal text color variables
txtund=$(tput sgr 0 1)          # Underline
txtbld=$(tput bold)             # Bold
bldred=${txtbld}$(tput setaf 1) # red
bldgrn=${txtbld}$(tput setaf 2) # green
bldyel=${txtbld}$(tput setaf 3) # yellow
txtrst=$(tput sgr0)             # Reset
info="${bldgrn}\n* INFO:${txtrst}"
warn="${bldyel}\n* WARNING:${txtrst}"
err="${bldred}\n* ERROR:${txtrst}"

# Check required script variables
_checkVariables()
{
	[[ ! -z "$PAN_HOST" ]] || { echo -e "$err Script variable is missing, exiting!" ; exit 1 ; }
	[[ ! -z "$PAN_PORT" ]] || { echo -e "$err Script variable is missing, exiting!" ; exit 1 ; }
	[[ ! -z "$PAN_USERNAME" ]] || { echo -e "$err Script variable is missing, exiting!" ; exit 1 ; }
	[[ ! -z "$PAN_PASSWORD" ]] || { echo -e "$err Script variable is missing, exiting!" ; exit 1 ; }
}

# Check working directory
_checkWorkingDirectory()
{
	ls | grep $(basename $0) &>/dev/null
	if [[ $? != 0 ]]
	then
		echo -e "$err Run this script from original location, exiting!" ; exit 1
	fi
}

# Check curl available
_checkCurlAvailable()
{
	curl --version &>/dev/null
	if [[ $? != 0 ]]
	then
		echo -e "$err Error on finding curl, install the curl utility, exiting!" ; exit 1
	fi
}

# Check openssl available
_checkOpenSSLAvailable()
{
	openssl version &>/dev/null
	if [[ $? != 0 ]]
	then
		echo -e "$err Error on finding openssl, install the openssl utility, exiting!" ; exit 1
	fi
}

# Check python3 available and version >=3.9
_checkPython3Available()
{
	python3 --version &>/dev/null
	if [[ $? != 0 ]]
	then
		echo -e "$err Error on finding python3, install the python3 utility, exiting!" ; exit 1
	fi

	PYTHON_VERSION=$(python3 -c 'import sys; print(".".join(map(str, sys.version_info[:2])))')
	REQUIRED_PYTHON_VERSION="3.9"

	if [[ "$(printf '%s\n%s\n' "$REQUIRED_PYTHON_VERSION" "$PYTHON_VERSION" | sort -V | head -n1)" != "$REQUIRED_PYTHON_VERSION" ]]; then
		echo -e "$err Python version is less than $REQUIRED_PYTHON_VERSION, please upgrade Python, exiting!" ; exit 1
	fi
}

# Check pip3 available
_checkPip3Available()
{
	pip3 --version &>/dev/null
	if [[ $? != 0 ]]
	then
		echo -e "$err Error on finding pip3, install the pip3 utility, exiting!" ; exit 1
	fi
}

# Install required python dependencies
_installPythonDependencies()
{
	PYTHON_DEPS=("aiohttp:aiohttp" "pan.xapi:pan-python" "treelib:treelib")

	for dep in "${PYTHON_DEPS[@]}"; do
		module_name="${dep%%:*}"
		package_name="${dep##*:}"

		python3 -c "import $module_name" &>/dev/null
		if [[ $? != 0 ]]
		then
			echo -e "$warn Installing python3 dependency: $package_name"
			PIP_DISABLE_PIP_VERSION_CHECK=1 pip3 install "$package_name" --no-warn-script-location
			if [[ $? != 0 ]]; then
				echo -e "$err Failed to install $package_name, exiting!" ; exit 1
			fi
		fi
	done
}

_main()
{
	#Pre-checks & validations
	echo -e "$info Performing pre-checks and validations..."

	_checkVariables
	_checkWorkingDirectory
	_checkCurlAvailable
	_checkOpenSSLAvailable
	_checkPython3Available
	_checkPip3Available
	_installPythonDependencies

	# Download pan-chainguard from GitHub
	echo -e "$info Downloading pan-chainguard from GitHub..."

	curl -LO https://github.com/PaloAltoNetworks/pan-chainguard/archive/refs/heads/main.zip

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to download pan-chainguard from GitHub, exiting!" ; exit 1
	fi

	if [[ ! -f "main.zip" ]]; then
		echo -e "$err Downloaded pan-chainguard file not found, exiting!" ; exit 1
	fi

	# Unzip pan-chainguard archive
	echo -e "$info Unzipping pan-chainguard archive..."

	unzip -o main.zip

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to unzip pan-chainguard archive, exiting!" ; exit 1
	fi

	mv pan-chainguard-main pan-chainguard

	cd pan-chainguard || { echo -e "$err Failed to change directory to pan-chainguard, exiting!" ; exit 1 ; }

	mv ../main.zip .

	# Download latest certificates from pan-chainguard-content
	echo -e "$info Downloading latest certificates from pan-chainguard-content..."

	mkdir -p tmp
	curl --output-dir tmp/ -LO https://raw.githubusercontent.com/PaloAltoNetworks/pan-chainguard-content/main/latest-certs/certificates-new.tgz

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to download certificates from pan-chainguard-content, exiting!" ; exit 1
	fi

	if [[ ! -f "tmp/certificates-new.tgz" ]]; then
		echo -e "$err Downloaded pan-chainguard-content file not found, exiting!" ; exit 1
	fi

	# Extract downloaded certificates
	echo -e "$info Extracting downloaded certificates..."

	tar -vxzf tmp/certificates-new.tgz -C tmp/ root/

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to extract pan-chainguard-content archive, exiting!" ; exit 1
	fi

	# Create .panrc file for pan-chainguard
	echo -e "$info Creating .panrc file for pan-chainguard..."

	PANRC_TAG="FW"

	{
	echo "hostname%${PANRC_TAG}=$PAN_HOST"
	echo "port%${PANRC_TAG}=$PAN_PORT"
	echo "api_username%${PANRC_TAG}=$PAN_USERNAME"
	echo "api_password%${PANRC_TAG}=$PAN_PASSWORD"
	} > .panrc

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to create .panrc file, exiting!" ; exit 1
	fi

	if [[ ! -f ".panrc" ]]; then
		echo -e "$err Created .panrc file not found, exiting!" ; exit 1
	fi

	# Fetch existing root certificates from the firewall
	echo -e "$info Fetching existing root certificates from the firewall..."

	bin/fling.py --verbose --tag $PANRC_TAG --certs tmp/pan-root-store.tgz

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to fetch existing root certificates on the firewall, exiting!" ; exit 1
	fi

	if [[ ! -f "tmp/pan-root-store.tgz" ]]; then
		echo -e "$err Downloaded pan-root-store file not found, exiting!" ; exit 1
	fi

	# Extract existing root certificates
	echo -e "$info Extracting existing root certificates..."

	mkdir -p tmp/pan-root-store
	tar -vxzf tmp/pan-root-store.tgz -C tmp/pan-root-store/

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to extract existing root certificates, exiting!" ; exit 1
	fi

	# Generate fingerprints of existing root certificates
	echo -e "$info Generating fingerprints of existing root certificates..."

	bin/cert-fingerprints.sh tmp/pan-root-store > tmp/pan-root-fingerprints.csv

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to generate certificate fingerprints, exiting!" ; exit 1
	fi

	if [[ ! -f "tmp/pan-root-fingerprints.csv" ]]; then
		echo -e "$err Generated certificate fingerprints file not found, exiting!" ; exit 1
	fi

	# Identify missing root certificates
	echo -e "$info Identifying missing root certificates..."

	mkdir -p tmp/missing-roots/root
	for f in tmp/root/*.pem; do
		[ -e "$f" ] || { echo -e "$err No .pem files found, exiting!" ; exit 1 ; }

		fp=$(openssl x509 -in "$f" -noout -fingerprint -sha256 | cut -d'=' -f2 | tr -d :)
		if ! grep -q "$fp" tmp/pan-root-fingerprints.csv; then
			echo "Identified missing root certificate with fingerprint '$fp'."
			cp "$f" tmp/missing-roots/root
		fi
	done

	# Compact missing root certificates
	echo -e "$info Compacting missing root certificates..."

	COPYFILE_DISABLE=1 tar --exclude='**/.DS_Store' --exclude='**/__MACOSX' -vczf tmp/missing-root-store-old.tgz -C tmp/missing-roots root/

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to create missing root store tarball, exiting!" ; exit 1
	fi

	if [[ ! -f "tmp/missing-root-store-old.tgz" ]]; then
		echo -e "$err Created missing root store tarball not found, exiting!" ; exit 1
	fi

	# Convert format of missing root certificates
	echo -e "$info Converting format of missing root certificates..."

	mkdir -p tmp/missing-roots/cer
	for f in tmp/missing-roots/root/*.pem; do
		[ -e "$f" ] || { echo -e "$err No .pem files found, exiting!" ; exit 1 ; }

		base=$(basename "$f" .pem)
		new="${base}.cer"
		echo "Converting format of '$base' from '.pem' to '.cer'."
		cp -- "$f" "tmp/missing-roots/cer/$new"
	done

	# Generate fingerprints of missing root certificates
	echo -e "$info Generating fingerprints of missing root certificates..."

	bin/cert-fingerprints.sh tmp/missing-roots/cer > tmp/missing-root-fingerprints.csv

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to generate certificate fingerprints, exiting!" ; exit 1
	fi

	if [[ ! -f "tmp/missing-root-fingerprints.csv" ]]; then
		echo -e "$err Generated missing root certificate fingerprints file not found, exiting!" ; exit 1
	fi

	# Create archive of missing root certificates
	echo -e "$info Creating archive of missing root certificates..."

	bin/link.py --verbose --fingerprints tmp/missing-root-fingerprints.csv --certs-old tmp/missing-root-store-old.tgz --certs-new tmp/missing-certificates-new.tgz

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to create missing certificates archive, exiting!" ; exit 1
	fi

	if [[ ! -f "tmp/missing-certificates-new.tgz" ]]; then
		echo -e "$err Created missing certificates archive not found, exiting!" ; exit 1
	fi

	# Update missing root certificates on the firewall
	echo -e "$info Updating missing root certificates on the firewall..."

	bin/guard.py --verbose --tag FW --certs tmp/missing-certificates-new.tgz --update --update-trusted --type root

	if [[ $? != 0 ]]; then
		echo -e "$err Failed to update custom root certificates on the firewall, exiting!" ; exit 1
	fi

	echo -e "$info Missing root certificate update process completed successfully."

	# Cleanup
	cd - &>/dev/null

	if [[ $? = 0 ]]; then
		rm -rf pan-chainguard
	fi	

}

_main
