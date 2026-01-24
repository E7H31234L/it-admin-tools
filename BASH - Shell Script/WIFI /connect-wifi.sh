#!/bin/bash

#================================================================================
# Script: connect-wifi.sh
# Purpose: Interactive Wi-Fi network connection tool
# Author: IT Admin Tools
# Version: 2.0
# Date: 2024-01-24
# Usage: ./connect-wifi.sh
# Dependencies: nmcli, systemctl
# Security Notes: Requires root for NetworkManager operations
#================================================================================

set -euo pipefail

# Input validation functions
validate_number() {
    local num="$1"
    if ! [[ "$num" =~ ^[0-9]+$ ]]; then
        echo "Error: Please enter a valid number."
        exit 1
    fi
}

validate_network_selection() {
    local selection="$1"
    local max_networks="$2"
    if [[ "$selection" -lt 1 || "$selection" -gt "$max_networks" ]]; then
        echo "Error: Please enter a number between 1 and $max_networks."
        exit 1
    fi
}

echo "Checking Network Manager Status"

if ! nmcli radio wifi &>/dev/null; then
    echo "Starting Network Manager"
    if ! systemctl enable NetworkManager &>/dev/null; then
        echo "Error: Failed to enable NetworkManager"
        exit 1
    fi
    if ! systemctl start NetworkManager &>/dev/null; then
        echo "Error: Failed to start NetworkManager"
        exit 1
    fi
else
    echo "Network Manager is already running"
fi

echo "Checking Radio Wifi Status"

if [ "$(nmcli radio wifi)" != 'enabled' ]; then
    echo "Starting Radio Wifi"
    if ! nmcli radio wifi on; then
        echo "Error: Failed to enable Wi-Fi radio"
        exit 1
    fi
else
    echo "Radio Wifi is already enabled"
fi

echo "Looking for Wifi Networks..."

# Get network list and count
network_list=$(nmcli dev wifi list | sort -k 7,7)
total_networks=$(echo "$network_list" | wc -l)

# Add line numbers to the network list
numbered_network_list=$(echo "$network_list" | awk '{print NR, $0}')

echo "$numbered_network_list"
echo

# Present a menu for the user to select a Wi-Fi network
read -p "Enter the number of the Wi-Fi network you want to connect to: " network_number

# Validate input
validate_number "$network_number"
validate_network_selection "$network_number" "$total_networks"

# Extract the selected SSID from the user's input
selected_network=$(echo "$numbered_network_list" | awk -v num="$network_number" '{gsub(/^[0-9]+ \*? /, ""); if (NR==num) print $1}')

# Connect to the selected network
if [ -n "$selected_network" ]; then
    echo "Connecting to: $selected_network"
    if ! nmcli --ask dev wifi connect "$selected_network"; then
        echo "Error: Failed to connect to $selected_network"
        exit 1
    fi
    echo "Successfully connected to $selected_network"
else
    echo "Error: No valid network selected."
    exit 1
fi
