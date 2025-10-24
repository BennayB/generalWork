#!/bin/bash

# Master Server Audit Script
# Comprehensive audit for Nginx + Prosody + Converse.js setup on Odroid H3

echo "=========================================="
echo "MASTER SERVER AUDIT SCRIPT"
echo "Odroid H3 + Nginx + Prosody + Converse.js"
echo "=========================================="
echo "Started at: $(date)"
echo ""

# Check if running as root or with sudo
if [ "$EUID" -ne 0 ]; then
    echo "WARNING: Not running as root. Some checks may fail."
    echo "Consider running with: sudo bash master_audit.sh"
    echo ""
fi

# Create audit directory with timestamp
AUDIT_DIR="/tmp/server_audit_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$AUDIT_DIR"
echo "Audit results will be saved to: $AUDIT_DIR"
echo ""

# Function to run audit and save output
run_audit() {
    local script_name="$1"
    local output_file="$2"
    local description="$3"
    
    echo "Running: $description"
    if [ -f "$script_name" ]; then
        bash "$script_name" > "$AUDIT_DIR/$output_file" 2>&1
        echo "  ✓ Complete - saved to $output_file"
    else
        echo "  ✗ Script not found: $script_name"
    fi
    echo ""
}

# Run all audit scripts
echo "=== RUNNING COMPREHENSIVE AUDIT ==="
echo ""

run_audit "server_audit.sh" "01_general_audit.txt" "General Server Audit"
run_audit "nginx_security_audit.sh" "02_nginx_security.txt" "Nginx Security Audit"
run_audit "prosody_audit.sh" "03_prosody_audit.txt" "Prosody XMPP Server Audit"
run_audit "converse_audit.sh" "04_converse_audit.txt" "Converse.js Web Client Audit"
run_audit "security_csp_audit.sh" "05_security_csp.txt" "Security & CSP Audit"

# Additional quick checks
echo "=== ADDITIONAL QUICK CHECKS ==="

# Check for common issues
echo "Running additional diagnostics..."

{
    echo "=== QUICK DIAGNOSTICS ==="
    echo "Date: $(date)"
    echo ""
    
    echo "=== DISK SPACE ==="
    df -h
    echo ""
    
    echo "=== MEMORY USAGE ==="
    free -h
    echo ""
    
    echo "=== SYSTEM LOAD ==="
    uptime
    echo ""
    
    echo "=== CRITICAL SERVICES STATUS ==="
    for service in nginx prosody ssh; do
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            echo "$service: RUNNING"
        else
            echo "$service: NOT RUNNING"
        fi
    done
    echo ""
    
    echo "=== NETWORK CONNECTIVITY ==="
    echo "Testing external connectivity:"
    ping -c 3 8.8.8.8 >/dev/null 2>&1 && echo "Internet: OK" || echo "Internet: FAILED"
    echo ""
    
    echo "=== RECENT SYSTEM ERRORS ==="
    echo "Last 10 system errors:"
    journalctl -p err -n 10 --no-pager 2>/dev/null || echo "Could not access system journal"
    
} > "$AUDIT_DIR/06_quick_diagnostics.txt" 2>&1

echo "  ✓ Quick diagnostics complete"
echo ""

# Create summary report
echo "=== GENERATING SUMMARY REPORT ==="

{
    echo "=========================================="
    echo "SERVER AUDIT SUMMARY REPORT"
    echo "=========================================="
    echo "Generated: $(date)"
    echo "Server: $(hostname)"
    echo "Audit Directory: $AUDIT_DIR"
    echo ""
    
    echo "=== FILES GENERATED ==="
    ls -la "$AUDIT_DIR"
    echo ""
    
    echo "=== CRITICAL FINDINGS TO REVIEW ==="
    echo ""
    
    echo "1. SERVICE STATUS:"
    for service in nginx prosody; do
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            echo "   ✓ $service is running"
        else
            echo "   ✗ $service is NOT running - CRITICAL"
        fi
    done
    echo ""
    
    echo "2. CONFIGURATION FILES:"
    config_files=(
        "/etc/nginx/nginx.conf"
        "/etc/prosody/prosody.cfg.lua"
        "/etc/nginx/sites-enabled"
    )
    
    for config in "${config_files[@]}"; do
        if [ -e "$config" ]; then
            echo "   ✓ $config exists"
        else
            echo "   ✗ $config missing - CHECK REQUIRED"
        fi
    done
    echo ""
    
    echo "3. SECURITY CHECKS:"
    if command -v ufw >/dev/null 2>&1; then
        if ufw status | grep -q "Status: active"; then
            echo "   ✓ UFW firewall is active"
        else
            echo "   ⚠ UFW firewall is inactive - REVIEW NEEDED"
        fi
    else
        echo "   ⚠ UFW not installed - REVIEW NEEDED"
    fi
    
    # Check for SSL certificates
    if [ -d /etc/letsencrypt/live ] && [ "$(ls -A /etc/letsencrypt/live 2>/dev/null)" ]; then
        echo "   ✓ Let's Encrypt certificates found"
    else
        echo "   ⚠ No Let's Encrypt certificates found - REVIEW NEEDED"
    fi
    echo ""
    
    echo "4. LOG FILES STATUS:"
    log_files=(
        "/var/log/nginx/error.log"
        "/var/log/prosody/prosody.log"
    )
    
    for log in "${log_files[@]}"; do
        if [ -f "$log" ]; then
            size=$(du -h "$log" 2>/dev/null | cut -f1)
            echo "   ✓ $log ($size)"
        else
            echo "   ⚠ $log missing"
        fi
    done
    echo ""
    
    echo "=== NEXT STEPS ==="
    echo "1. Review all generated audit files in: $AUDIT_DIR"
    echo "2. Address any CRITICAL issues found above"
    echo "3. Check configuration files for proper settings"
    echo "4. Verify SSL/TLS certificates are valid"
    echo "5. Test web services and XMPP connectivity"
    echo "6. Review security settings and CSP policies"
    echo ""
    
    echo "=== RECOMMENDED ACTIONS ==="
    echo "• Run 'nginx -t' to test Nginx configuration"
    echo "• Check Prosody logs for any errors"
    echo "• Test XMPP connectivity with a client"
    echo "• Verify Converse.js is loading properly"
    echo "• Review firewall rules and open ports"
    echo "• Check SSL certificate expiration dates"
    echo ""
    
} > "$AUDIT_DIR/00_SUMMARY_REPORT.txt"

echo "  ✓ Summary report generated"
echo ""

# Final output
echo "=========================================="
echo "MASTER AUDIT COMPLETE"
echo "=========================================="
echo "Completed at: $(date)"
echo ""
echo "All audit results saved to: $AUDIT_DIR"
echo ""
echo "Key files to review:"
echo "  • $AUDIT_DIR/00_SUMMARY_REPORT.txt (START HERE)"
echo "  • $AUDIT_DIR/01_general_audit.txt"
echo "  • $AUDIT_DIR/02_nginx_security.txt"
echo "  • $AUDIT_DIR/03_prosody_audit.txt"
echo "  • $AUDIT_DIR/04_converse_audit.txt"
echo "  • $AUDIT_DIR/05_security_csp.txt"
echo ""
echo "To view the summary report:"
echo "  cat $AUDIT_DIR/00_SUMMARY_REPORT.txt"
echo ""
echo "To copy audit results for analysis:"
echo "  tar -czf server_audit_$(date +%Y%m%d).tar.gz -C /tmp $(basename $AUDIT_DIR)"
echo ""