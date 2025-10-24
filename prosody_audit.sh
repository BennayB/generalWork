#!/bin/bash

# Prosody XMPP Server Configuration Audit Script

echo "=========================================="
echo "PROSODY XMPP SERVER AUDIT - $(date)"
echo "=========================================="

# Check if prosody is installed
if ! command -v prosody >/dev/null 2>&1; then
    echo "ERROR: Prosody not found!"
    exit 1
fi

echo "=== PROSODY VERSION AND STATUS ==="
prosody --version 2>/dev/null || echo "Could not get Prosody version"

echo -e "\n=== PROSODY CONFIGURATION ANALYSIS ==="
if [ -f /etc/prosody/prosody.cfg.lua ]; then
    echo "Main configuration file: /etc/prosody/prosody.cfg.lua"
    
    # Check for enabled modules
    echo -e "\nEnabled modules:"
    grep -n "modules_enabled" /etc/prosody/prosody.cfg.lua -A 20 | grep -E "\".*\"" || echo "Could not find modules list"
    
    # Check for virtual hosts
    echo -e "\nVirtual hosts:"
    grep -n "VirtualHost" /etc/prosody/prosody.cfg.lua /etc/prosody/conf.d/* 2>/dev/null || echo "No virtual hosts found"
    
    # Check for SSL configuration
    echo -e "\nSSL Configuration:"
    grep -n -E "(ssl|certificate)" /etc/prosody/prosody.cfg.lua /etc/prosody/conf.d/* 2>/dev/null || echo "No SSL configuration found"
    
    # Check for HTTP modules (for BOSH/WebSocket)
    echo -e "\nHTTP/BOSH/WebSocket Configuration:"
    grep -n -E "(http|bosh|websocket)" /etc/prosody/prosody.cfg.lua /etc/prosody/conf.d/* 2>/dev/null || echo "No HTTP/BOSH/WebSocket configuration found"
    
    # Check for cross-domain settings
    echo -e "\nCross-domain settings:"
    grep -n -E "(cross_domain|consider_bosh_secure)" /etc/prosody/prosody.cfg.lua /etc/prosody/conf.d/* 2>/dev/null || echo "No cross-domain settings found"
fi

echo -e "\n=== PROSODY CERTIFICATES ==="
if [ -d /etc/prosody/certs ]; then
    echo "Prosody certificates directory:"
    ls -la /etc/prosody/certs/
    
    # Check certificate validity
    for cert in /etc/prosody/certs/*.crt; do
        if [ -f "$cert" ]; then
            echo "Certificate: $cert"
            openssl x509 -in "$cert" -noout -subject -dates 2>/dev/null || echo "  Could not read certificate"
        fi
    done
fi

echo -e "\n=== PROSODY MODULES ==="
if [ -d /usr/lib/prosody/modules ]; then
    echo "Available modules:"
    ls /usr/lib/prosody/modules/ | head -20
    echo "... (showing first 20 modules)"
fi

if [ -d /etc/prosody/modules ]; then
    echo "Custom modules:"
    ls -la /etc/prosody/modules/
fi

echo -e "\n=== PROSODY LOGS ==="
prosody_logs=(
    "/var/log/prosody/prosody.log"
    "/var/log/prosody/prosody.err"
)

for log in "${prosody_logs[@]}"; do
    if [ -f "$log" ]; then
        echo "Log file: $log"
        echo "Size: $(du -h "$log" | cut -f1)"
        echo "Last modified: $(stat -c %y "$log" | cut -d'.' -f1)"
        echo "Recent entries (last 10 lines):"
        tail -10 "$log" | sed 's/^/  /'
        echo ""
    else
        echo "Log file not found: $log"
    fi
done

echo -e "\n=== PROSODY NETWORK CONFIGURATION ==="
echo "Checking prosody listening ports:"
ss -tuln | grep -E ":5222|:5223|:5269|:5280|:5281" || echo "No standard XMPP ports found listening"

echo -e "\n=== PROSODY USERS ==="
if [ -d /var/lib/prosody ]; then
    echo "Prosody data directory:"
    ls -la /var/lib/prosody/
    
    # Check for user accounts (be careful with privacy)
    echo -e "\nVirtual host directories:"
    find /var/lib/prosody -type d -name "*.*" 2>/dev/null | head -10
fi

echo -e "\n=========================================="
echo "PROSODY AUDIT COMPLETE"
echo "=========================================="