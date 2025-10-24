#!/bin/bash

# Security and CSP (Content Security Policy) Audit Script

echo "=========================================="
echo "SECURITY & CSP AUDIT - $(date)"
echo "=========================================="

echo "=== FIREWALL STATUS (UFW) ==="
if command -v ufw >/dev/null 2>&1; then
    echo "UFW Status:"
    ufw status verbose
    echo -e "\nUFW Rules:"
    ufw show raw 2>/dev/null | head -20
else
    echo "UFW not installed or not available"
fi

echo -e "\n=== IPTABLES RULES ==="
if command -v iptables >/dev/null 2>&1; then
    echo "Current iptables rules:"
    iptables -L -n -v | head -30
else
    echo "iptables not available"
fi

echo -e "\n=== OPEN PORTS AND SERVICES ==="
echo "Listening ports:"
ss -tuln | sort

echo -e "\nActive network connections:"
ss -tun | grep ESTAB | head -10

echo -e "\n=== NGINX SECURITY HEADERS ANALYSIS ==="
if [ -d /etc/nginx ]; then
    echo "Searching for security headers in Nginx configuration..."
    
    # Security headers to check for
    headers=(
        "X-Frame-Options"
        "X-Content-Type-Options"
        "X-XSS-Protection"
        "Strict-Transport-Security"
        "Content-Security-Policy"
        "Referrer-Policy"
        "Permissions-Policy"
        "X-Permitted-Cross-Domain-Policies"
    )
    
    for header in "${headers[@]}"; do
        echo "Checking for $header:"
        grep -r -n -i "$header" /etc/nginx/ 2>/dev/null | head -5 | sed 's/^/  /' || echo "  Not found"
    done
fi

echo -e "\n=== CONTENT SECURITY POLICY ANALYSIS ==="
# Check for CSP in various locations
csp_locations=(
    "/etc/nginx/sites-enabled"
    "/etc/nginx/sites-available"
    "/var/www"
    "/usr/share/nginx"
    "/srv/www"
)

for location in "${csp_locations[@]}"; do
    if [ -d "$location" ]; then
        echo "Checking CSP in: $location"
        find "$location" -type f \( -name "*.conf" -o -name "*.html" -o -name "*.php" \) -exec grep -l -i "content-security-policy" {} \; 2>/dev/null | while read file; do
            echo "  CSP found in: $file"
            grep -n -i "content-security-policy" "$file" | sed 's/^/    /'
        done
    fi
done

echo -e "\n=== SSL/TLS CONFIGURATION ANALYSIS ==="
# Check SSL configuration
if [ -d /etc/nginx ]; then
    echo "SSL protocols and ciphers:"
    grep -r -n -E "(ssl_protocols|ssl_ciphers|ssl_prefer_server_ciphers)" /etc/nginx/ 2>/dev/null || echo "No SSL configuration found"
    
    echo -e "\nSSL certificates:"
    grep -r -n -E "(ssl_certificate|ssl_certificate_key)" /etc/nginx/ 2>/dev/null || echo "No SSL certificates configured"
fi

echo -e "\n=== CERTIFICATE ANALYSIS ==="
# Check certificate validity and security
cert_dirs=("/etc/ssl" "/etc/letsencrypt/live" "/etc/prosody/certs" "/etc/nginx/ssl")
for cert_dir in "${cert_dirs[@]}"; do
    if [ -d "$cert_dir" ]; then
        echo "Certificates in: $cert_dir"
        find "$cert_dir" -name "*.crt" -o -name "*.pem" | while read cert; do
            if [ -f "$cert" ]; then
                echo "  Certificate: $cert"
                # Check certificate details
                openssl x509 -in "$cert" -noout -subject -issuer -dates 2>/dev/null | sed 's/^/    /' || echo "    Could not read certificate"
                
                # Check certificate strength
                key_length=$(openssl x509 -in "$cert" -noout -text 2>/dev/null | grep "Public-Key:" | sed 's/.*(\([0-9]*\) bit).*/\1/')
                if [ ! -z "$key_length" ]; then
                    echo "    Key length: $key_length bits"
                    if [ "$key_length" -lt 2048 ]; then
                        echo "    WARNING: Key length less than 2048 bits"
                    fi
                fi
            fi
        done
    fi
done

echo -e "\n=== PROSODY SECURITY CONFIGURATION ==="
if [ -f /etc/prosody/prosody.cfg.lua ]; then
    echo "Prosody security settings:"
    
    # Check for security-related modules
    echo "Security modules:"
    grep -n -E "(tls|sasl|dialback|s2s_secure)" /etc/prosody/prosody.cfg.lua | head -10 | sed 's/^/  /'
    
    # Check SSL/TLS settings
    echo "SSL/TLS configuration:"
    grep -n -E "(ssl|certificate)" /etc/prosody/prosody.cfg.lua | head -10 | sed 's/^/  /'
    
    # Check for cross-domain settings
    echo "Cross-domain settings:"
    grep -n -E "(cross_domain|consider_bosh_secure|consider_websocket_secure)" /etc/prosody/prosody.cfg.lua | sed 's/^/  /'
fi

echo -e "\n=== SYSTEM SECURITY CHECKS ==="
# Check for important security files
security_files=(
    "/etc/ssh/sshd_config"
    "/etc/fail2ban/jail.conf"
    "/etc/hosts.deny"
    "/etc/hosts.allow"
)

for file in "${security_files[@]}"; do
    if [ -f "$file" ]; then
        echo "$file exists"
        case "$file" in
            *sshd_config)
                echo "  SSH security settings:"
                grep -E "(PermitRootLogin|PasswordAuthentication|Port)" "$file" | sed 's/^/    /'
                ;;
            *jail.conf)
                echo "  Fail2ban is configured"
                ;;
        esac
    else
        echo "$file not found"
    fi
done

echo -e "\n=== RECENT SECURITY LOGS ==="
# Check for security-related log entries
log_files=(
    "/var/log/auth.log"
    "/var/log/fail2ban.log"
    "/var/log/nginx/error.log"
)

for log in "${log_files[@]}"; do
    if [ -f "$log" ]; then
        echo "Recent entries from $log:"
        tail -10 "$log" 2>/dev/null | sed 's/^/  /'
        echo ""
    fi
done

echo -e "\n=== NETWORK SECURITY ANALYSIS ==="
# Check for suspicious network activity
echo "Network connections by state:"
ss -s

echo -e "\nTop connecting IPs (if access log exists):"
if [ -f /var/log/nginx/access.log ]; then
    awk '{print $1}' /var/log/nginx/access.log | sort | uniq -c | sort -nr | head -10 | sed 's/^/  /'
fi

echo -e "\n=========================================="
echo "SECURITY & CSP AUDIT COMPLETE"
echo "=========================================="