#!/bin/bash
set -e

echo "Starting Moodle container..."

# Set proper permissions for moodledata
if [ -d "/var/moodledata" ]; then
    chown -R www-data:www-data /var/moodledata
    chmod -R 777 /var/moodledata
fi

# Set proper permissions for Moodle codebase
if [ -d "/var/www/html" ]; then
    chown -R www-data:www-data /var/www/html
    find /var/www/html -type d -exec chmod 755 {} \;
    find /var/www/html -type f -exec chmod 644 {} \;
fi

# Install additional plugins from customplugins directory if they exist
if [ -d "/var/www/html/local/customplugins" ] && [ "$(ls -A /var/www/html/local/customplugins)" ]; then
    echo "Checking for additional plugins in customplugins directory..."
    
    # Function to copy plugin to appropriate directory
    install_custom_plugin() {
        local plugin_path=$1
        local plugin_name=$(basename "$plugin_path")
        
        # Determine plugin type from directory structure or version.php
        if [ -f "$plugin_path/version.php" ]; then
            # Try to detect plugin type from version.php
            local plugin_type=$(grep -oP "component\s*=\s*['\"][^'\"]*['\"]" "$plugin_path/version.php" | head -1 | sed "s/.*['\"]\([^'\"]*\)['\"].*/\1/" | cut -d'_' -f1)
            
            # Map component prefixes to directories
            case "$plugin_type" in
                "mod")
                    target_dir="/var/www/html/mod/$plugin_name"
                    ;;
                "block")
                    target_dir="/var/www/html/blocks/$plugin_name"
                    ;;
                "local")
                    target_dir="/var/www/html/local/$plugin_name"
                    ;;
                "theme")
                    target_dir="/var/www/html/theme/$plugin_name"
                    ;;
                "atto")
                    target_dir="/var/www/html/lib/editor/atto/plugins/$plugin_name"
                    ;;
                "availability")
                    target_dir="/var/www/html/availability/condition/$plugin_name"
                    ;;
                "report")
                    target_dir="/var/www/html/admin/report/$plugin_name"
                    ;;
                *)
                    # Default to local if unknown
                    target_dir="/var/www/html/local/$plugin_name"
                    ;;
            esac
            
            # Copy plugin if target doesn't exist
            if [ ! -d "$target_dir" ]; then
                echo "Installing custom plugin: $plugin_name to $target_dir"
                cp -r "$plugin_path" "$target_dir"
                chown -R www-data:www-data "$target_dir"
                chmod -R 755 "$target_dir"
            fi
        fi
    }
    
    # Process each plugin in customplugins directory
    for plugin_dir in /var/www/html/local/customplugins/*; do
        if [ -d "$plugin_dir" ]; then
            install_custom_plugin "$plugin_dir"
        fi
    done
fi

# Run Moodle upgrade if config.php exists (Moodle is installed)
if [ -f "/var/www/html/config.php" ]; then
    echo "Running Moodle upgrade to install any new plugins..."
    php /var/www/html/admin/cli/upgrade.php --non-interactive || true
fi

# Execute the original entrypoint
exec "$@"
