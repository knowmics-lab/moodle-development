#!/bin/bash
set -e

echo "Starting Moodle container..."

MOODLE_ROOT="/var/www/html"
MOODLE_DATA="/var/moodledata"

# Bootstrap: if ./moodle is empty (first run), copy Moodle+plugins from image
if [ ! -f "${MOODLE_ROOT}/index.php" ]; then
    echo "Populating empty moodle directory from image..."
    cp -a /usr/src/moodle-backup/. "${MOODLE_ROOT}/"
fi

# Set proper permissions for moodledata
if [ -d "${MOODLE_DATA}" ]; then
    chown -R www-data:www-data "${MOODLE_DATA}"
    chmod -R 777 "${MOODLE_DATA}"
fi

# Moodle installer defaults to /var/www/moodledata and checks if parent (/var/www) is writable.
# Create symlink so /var/www/moodledata -> /var/moodledata, and make /var/www writable for the check.
if [ ! -e "/var/www/moodledata" ]; then
    ln -sf /var/moodledata /var/www/moodledata
fi
chmod 775 /var/www && chgrp www-data /var/www

# Set proper permissions for Moodle codebase
if [ -d "${MOODLE_ROOT}" ]; then
    chown -R www-data:www-data "${MOODLE_ROOT}"
    find "${MOODLE_ROOT}" -type d -exec chmod 755 {} \;
    find "${MOODLE_ROOT}" -type f -exec chmod 644 {} \;
fi

# Install additional plugins from customplugins directory if they exist
if [ -d "${MOODLE_ROOT}/local/customplugins" ] && [ "$(ls -A ${MOODLE_ROOT}/local/customplugins 2>/dev/null)" ]; then
    echo "Checking for additional plugins in customplugins directory..."
    
    install_custom_plugin() {
        local plugin_path=$1
        local plugin_name=$(basename "$plugin_path")
        
        if [ -f "$plugin_path/version.php" ]; then
            local plugin_type=$(grep -oP "component\s*=\s*['\"][^'\"]*['\"]" "$plugin_path/version.php" 2>/dev/null | head -1 | sed "s/.*['\"]\([^'\"]*\)['\"].*/\1/" | cut -d'_' -f1)
            
            case "$plugin_type" in
                "mod") target_dir="${MOODLE_ROOT}/mod/$plugin_name" ;;
                "block") target_dir="${MOODLE_ROOT}/blocks/$plugin_name" ;;
                "local") target_dir="${MOODLE_ROOT}/local/$plugin_name" ;;
                "theme") target_dir="${MOODLE_ROOT}/theme/$plugin_name" ;;
                "atto") target_dir="${MOODLE_ROOT}/lib/editor/atto/plugins/$plugin_name" ;;
                "availability") target_dir="${MOODLE_ROOT}/availability/condition/$plugin_name" ;;
                "report") target_dir="${MOODLE_ROOT}/admin/report/$plugin_name" ;;
                *) target_dir="${MOODLE_ROOT}/local/$plugin_name" ;;
            esac
            
            if [ ! -d "$target_dir" ]; then
                echo "Installing custom plugin: $plugin_name to $target_dir"
                cp -r "$plugin_path" "$target_dir"
                chown -R www-data:www-data "$target_dir"
                chmod -R 755 "$target_dir"
            fi
        fi
    }
    
    for plugin_dir in ${MOODLE_ROOT}/local/customplugins/*; do
        [ -d "$plugin_dir" ] && install_custom_plugin "$plugin_dir"
    done
fi

# Run Moodle upgrade if config.php exists (Moodle is installed)
if [ -f "${MOODLE_ROOT}/config.php" ]; then
    echo "Running Moodle upgrade to install any new plugins..."
    php "${MOODLE_ROOT}/admin/cli/upgrade.php" --non-interactive || true
fi

echo "Moodle container started...Starting Apache..."
exec "$@"
