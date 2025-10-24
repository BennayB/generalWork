#!/bin/bash

# Converse.js and Web Client Audit Script

echo "=========================================="
echo "CONVERSE.JS WEB CLIENT AUDIT - $(date)"
echo "=========================================="

echo "=== SEARCHING FOR CONVERSE.JS INSTALLATIONS ==="
# Search for converse.js files in common web directories
web_dirs=("/var/www" "/usr/share/nginx" "/srv/www" "/opt/www")
converse_found=false

for dir in "${web_dirs[@]}"; do
    if [ -d "$dir" ]; then
        echo "Searching in: $dir"
        find "$dir" -type f -name "*converse*" 2>/dev/null | while read file; do
            echo "  Found: $file"
            converse_found=true
        done
        
        # Look for HTML files that might contain converse.js
        find "$dir" -type f -name "*.html" 2>/dev/null | while read html_file; do
            if grep -l "converse" "$html_file" 2>/dev/null; then
                echo "  HTML file with converse reference: $html_file"
            fi
        done
    fi
done

echo -e "\n=== WEB DIRECTORY STRUCTURE ==="
for dir in "${web_dirs[@]}"; do
    if [ -d "$dir" ]; then
        echo "Directory: $dir"
        ls -la "$dir" 2>/dev/null | head -20
        echo ""
    fi
done

echo -e "\n=== JAVASCRIPT AND CSS FILES ==="
for dir in "${web_dirs[@]}"; do
    if [ -d "$dir" ]; then
        echo "JavaScript files in $dir:"
        find "$dir" -name "*.js" -type f 2>/dev/null | head -10
        echo "CSS files in $dir:"
        find "$dir" -name "*.css" -type f 2>/dev/null | head -10
        echo ""
    fi
done

echo -e "\n=== HTML FILE ANALYSIS ==="
# Analyze HTML files for XMPP/chat related content
for dir in "${web_dirs[@]}"; do
    if [ -d "$dir" ]; then
        find "$dir" -name "*.html" -type f 2>/dev/null | while read html_file; do
            echo "Analyzing: $html_file"
            
            # Check for XMPP/chat related content
            if grep -i -E "(xmpp|bosh|websocket|converse|chat)" "$html_file" >/dev/null 2>&1; then
                echo "  Contains XMPP/chat references:"
                grep -n -i -E "(xmpp|bosh|websocket|converse|chat)" "$html_file" | head -5 | sed 's/^/    /'
            fi
            
            # Check for Content Security Policy
            if grep -i "content-security-policy" "$html_file" >/dev/null 2>&1; then
                echo "  CSP found:"
                grep -n -i "content-security-policy" "$html_file" | sed 's/^/    /'
            fi
            
            # Check for JavaScript includes
            echo "  JavaScript includes:"
            grep -n -E "<script.*src=" "$html_file" | head -5 | sed 's/^/    /'
            echo ""
        done
    fi
done

echo -e "\n=== CONFIGURATION FILE SEARCH ==="
# Look for configuration files
config_patterns=("config.js" "*.json" "*.conf" "*.cfg")
for dir in "${web_dirs[@]}"; do
    if [ -d "$dir" ]; then
        for pattern in "${config_patterns[@]}"; do
            find "$dir" -name "$pattern" -type f 2>/dev/null | while read config_file; do
                echo "Config file: $config_file"
                if [[ "$config_file" == *"converse"* ]] || grep -l -i -E "(xmpp|bosh|prosody)" "$config_file" >/dev/null 2>&1; then
                    echo "  Contains XMPP configuration:"
                    grep -n -i -E "(xmpp|bosh|prosody|websocket)" "$config_file" | head -10 | sed 's/^/    /'
                fi
            done
        done
    fi
done

echo -e "\n=== NGINX VIRTUAL HOST WEB ROOTS ==="
if [ -d /etc/nginx/sites-enabled ]; then
    for site in /etc/nginx/sites-enabled/*; do
        if [ -f "$site" ]; then
            echo "Site: $site"
            echo "  Document roots:"
            grep -n "root\s" "$site" | sed 's/^/    /'
            echo "  Index files:"
            grep -n "index\s" "$site" | sed 's/^/    /'
            echo "  Location blocks:"
            grep -n "location" "$site" | sed 's/^/    /'
            echo ""
        fi
    done
fi

echo -e "\n=== CHECKING FOR COMMON CHAT APPLICATIONS ==="
# Check for other common web chat applications
chat_indicators=("rocket" "mattermost" "slack" "discord" "element" "riot")
for dir in "${web_dirs[@]}"; do
    if [ -d "$dir" ]; then
        for indicator in "${chat_indicators[@]}"; do
            find "$dir" -iname "*$indicator*" -type f 2>/dev/null | head -5 | while read file; do
                echo "Found $indicator related file: $file"
            done
        done
    fi
done

echo -e "\n=== WEB SERVER ACCESS LOGS ANALYSIS ==="
# Analyze recent web access for chat-related requests
access_logs=("/var/log/nginx/access.log" "/var/log/apache2/access.log")
for log in "${access_logs[@]}"; do
    if [ -f "$log" ]; then
        echo "Analyzing: $log"
        echo "  Recent chat/XMPP related requests:"
        tail -1000 "$log" 2>/dev/null | grep -E "(converse|xmpp|bosh|websocket|chat)" | tail -10 | sed 's/^/    /'
        echo ""
    fi
done

echo -e "\n=========================================="
echo "CONVERSE.JS WEB CLIENT AUDIT COMPLETE"
echo "=========================================="