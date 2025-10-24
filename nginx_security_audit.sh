#!/bin/bash

# Nginx Security Configuration Audit Script

echo "=========================================="
echo "NGINX SECURITY AUDIT - $(date)"
echo "=========================================="

# Check if nginx is installed
if ! command -v nginx >/dev/null 2>&1; then
    echo "ERROR: Nginx not found!"
    exit 1
fi

echo "=== NGINX VERSION AND MODULES ==="
nginx -V 2>&1

echo -e "\n=== MAIN CONFIGURATION ANALYSIS ==="
if [ -f /etc/nginx/nginx.conf ]; then
    echo "Checking main nginx.conf for security settings..."
    
    # Check for security headers
    echo -e "\nSecurity Headers Check:"
    grep -n -E "(add_header|X-Frame-Options|X-Content-Type-Options|X-XSS-Protection|Strict-Transport-Security|Content-Security-Policy)" /etc/nginx/nginx.conf /etc/nginx/sites-enabled/* 2>/dev/null || echo "No security headers found in main config"
    
    # Check server tokens
    echo -e "\nServer Tokens:"
    grep -n "server_tokens" /etc/nginx/nginx.conf /etc/nginx/sites-enabled/* 2>/dev/null || echo "server_tokens not explicitly set"
    
    # Check SSL configuration
    echo -e "\nSSL Configuration:"
    grep -n -E "(ssl_protocols|ssl_ciphers|ssl_prefer_server_ciphers)" /etc/nginx/nginx.conf /etc/nginx/sites-enabled/* 2>/dev/null || echo "No SSL configuration found"
    
    # Check for rate limiting
    echo -e "\nRate Limiting:"
    grep -n -E "(limit_req|limit_conn)" /etc/nginx/nginx.conf /etc/nginx/sites-enabled/* 2>/dev/null || echo "No rate limiting configured"
    
    # Check for proxy settings (for reverse proxy)
    echo -e "\nProxy Configuration:"
    grep -n -E "(proxy_pass|proxy_set_header|proxy_hide_header)" /etc/nginx/nginx.conf /etc/nginx/sites-enabled/* 2>/dev/null || echo "No proxy configuration found"
fi

echo -e "\n=== VIRTUAL HOST ANALYSIS ==="
if [ -d /etc/nginx/sites-enabled ]; then
    for site in /etc/nginx/sites-enabled/*; do
        if [ -f "$site" ]; then
            echo "Analyzing: $site"
            echo "Server names:"
            grep -n "server_name" "$site" || echo "  No server_name found"
            echo "Listen directives:"
            grep -n "listen" "$site" || echo "  No listen directives found"
            echo "SSL configuration:"
            grep -n -E "(ssl_certificate|ssl_certificate_key)" "$site" || echo "  No SSL certificates configured"
            echo "Location blocks:"
            grep -n -A2 "location" "$site" || echo "  No location blocks found"
            echo "---"
        fi
    done
fi

echo -e "\n=== SSL CERTIFICATE STATUS ==="
# Check for Let's Encrypt certificates
if [ -d /etc/letsencrypt/live ]; then
    echo "Let's Encrypt certificates found:"
    for cert_dir in /etc/letsencrypt/live/*/; do
        domain=$(basename "$cert_dir")
        if [ -f "$cert_dir/cert.pem" ]; then
            echo "Domain: $domain"
            openssl x509 -in "$cert_dir/cert.pem" -noout -dates 2>/dev/null || echo "  Could not read certificate"
        fi
    done
fi

# Check for other SSL certificates
echo -e "\nOther SSL certificates:"
find /etc/ssl /etc/nginx -name "*.crt" -o -name "*.pem" 2>/dev/null | while read cert; do
    echo "Certificate: $cert"
    openssl x509 -in "$cert" -noout -subject -dates 2>/dev/null || echo "  Could not read certificate"
done

echo -e "\n=== NGINX ERROR LOG ANALYSIS ==="
if [ -f /var/log/nginx/error.log ]; then
    echo "Recent errors (last 20 lines):"
    tail -20 /var/log/nginx/error.log
else
    echo "Error log not found"
fi

echo -e "\n=== CONFIGURATION TEST ==="
nginx -t 2>&1

echo -e "\n=========================================="
echo "NGINX SECURITY AUDIT COMPLETE"
echo "=========================================="