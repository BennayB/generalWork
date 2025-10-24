#!/bin/bash

# Comprehensive Server Audit Script for Nginx + Prosody + Converse.js Setup
# Run this on your Odroid H3 Debian 12 server

echo "=========================================="
echo "SERVER AUDIT REPORT - $(date)"
echo "=========================================="

# System Information
echo -e "\n=== SYSTEM INFORMATION ==="
echo "Hostname: $(hostname)"
echo "OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'"' -f2)"
echo "Kernel: $(uname -r)"
echo "Architecture: $(uname -m)"
echo "Uptime: $(uptime -p)"
echo "Load Average: $(uptime | awk -F'load average:' '{print $2}')"

# Network Configuration
echo -e "\n=== NETWORK CONFIGURATION ==="
echo "IP Addresses:"
ip addr show | grep -E "inet [0-9]" | awk '{print $2, $NF}'
echo -e "\nListening Ports:"
ss -tuln | grep LISTEN

# Service Status
echo -e "\n=== SERVICE STATUS ==="
services=("nginx" "prosody" "ufw")
for service in "${services[@]}"; do
    if systemctl is-active --quiet "$service"; then
        status="ACTIVE"
    else
        status="INACTIVE"
    fi
    echo "$service: $status"
    if [ "$service" = "nginx" ] || [ "$service" = "prosody" ]; then
        systemctl status "$service" --no-pager -l | head -10
        echo ""
    fi
done

# UFW Firewall Status
echo -e "\n=== UFW FIREWALL STATUS ==="
if command -v ufw >/dev/null 2>&1; then
    ufw status verbose
else
    echo "UFW not installed"
fi

# Nginx Configuration Audit
echo -e "\n=== NGINX CONFIGURATION AUDIT ==="
if [ -f /etc/nginx/nginx.conf ]; then
    echo "Main config file: /etc/nginx/nginx.conf"
    echo "Nginx version: $(nginx -v 2>&1)"
    echo "Config test: $(nginx -t 2>&1)"
    
    echo -e "\nEnabled sites:"
    if [ -d /etc/nginx/sites-enabled ]; then
        ls -la /etc/nginx/sites-enabled/
    fi
    
    echo -e "\nAvailable sites:"
    if [ -d /etc/nginx/sites-available ]; then
        ls -la /etc/nginx/sites-available/
    fi
    
    echo -e "\nSSL Certificates:"
    find /etc/ssl /etc/letsencrypt -name "*.crt" -o -name "*.pem" 2>/dev/null | head -10
else
    echo "Nginx not found or not installed"
fi

# Prosody Configuration Audit
echo -e "\n=== PROSODY CONFIGURATION AUDIT ==="
if [ -f /etc/prosody/prosody.cfg.lua ]; then
    echo "Main config file: /etc/prosody/prosody.cfg.lua"
    echo "Prosody version: $(prosody --version 2>/dev/null || echo 'Version check failed')"
    
    echo -e "\nProsody modules directory:"
    if [ -d /etc/prosody/conf.d ]; then
        ls -la /etc/prosody/conf.d/
    fi
    
    echo -e "\nProsody certificates:"
    if [ -d /etc/prosody/certs ]; then
        ls -la /etc/prosody/certs/
    fi
else
    echo "Prosody not found or not installed"
fi

# Web Root and Converse.js Audit
echo -e "\n=== WEB ROOT AND CONVERSE.JS AUDIT ==="
web_roots=("/var/www" "/usr/share/nginx" "/srv/www")
for root in "${web_roots[@]}"; do
    if [ -d "$root" ]; then
        echo "Web root: $root"
        find "$root" -maxdepth 3 -type f -name "*.html" -o -name "*.js" -o -name "converse*" 2>/dev/null
    fi
done

# Log Files Check
echo -e "\n=== LOG FILES STATUS ==="
log_files=(
    "/var/log/nginx/access.log"
    "/var/log/nginx/error.log"
    "/var/log/prosody/prosody.log"
    "/var/log/prosody/prosody.err"
)

for log in "${log_files[@]}"; do
    if [ -f "$log" ]; then
        size=$(du -h "$log" | cut -f1)
        modified=$(stat -c %y "$log" | cut -d'.' -f1)
        echo "$log: $size (modified: $modified)"
        echo "  Last 3 lines:"
        tail -3 "$log" | sed 's/^/    /'
    else
        echo "$log: NOT FOUND"
    fi
done

# Process Information
echo -e "\n=== RUNNING PROCESSES ==="
echo "Nginx processes:"
ps aux | grep nginx | grep -v grep
echo -e "\nProsody processes:"
ps aux | grep prosody | grep -v grep

# Disk Usage
echo -e "\n=== DISK USAGE ==="
df -h | grep -E "(Filesystem|/dev/)"

# Memory Usage
echo -e "\n=== MEMORY USAGE ==="
free -h

echo -e "\n=========================================="
echo "AUDIT COMPLETE - $(date)"
echo "=========================================="