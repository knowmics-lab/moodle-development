#!/bin/bash
set -e

echo "Installing Moodle plugins..."

WORKDIR="/var/www/html"

# Plugin repository URLs (using GitHub repositories where available)
# Note: These are example URLs - actual plugin repositories may vary
# Users should update these URLs based on actual plugin sources

PLUGINS=(
    # Activity modules (format: "full_name|directory|repo_url")
    "choicegroup|mod|https://github.com/ndunand/moodle-mod_choicegroup.git"
    "reservation|mod|https://github.com/catalyst/moodle-mod_reservation.git"
    
    # Blocks
    "course_status|blocks|https://github.com/catalyst/moodle-block_course_status.git"
    "qrcode|blocks|https://github.com/catalyst/moodle-block_qrcode.git"
    "user_cohorts|blocks|https://github.com/catalyst/moodle-block_user_cohorts.git"
    
    # Editor plugins
    "teamsmeeting|lib/editor/atto/plugins|https://github.com/catalyst/moodle-atto_teamsmeeting.git"
    
    # Availability conditions
    "ipaddress|availability/condition|https://github.com/catalyst/moodle-availability_ipaddress.git"
    
    # Reports
    "allbackups|admin/report|https://github.com/catalyst/moodle-report_allbackups.git"
    
    # Themes
    "academi|theme|https://github.com/catalyst/moodle-theme_academi.git"
    "boost_o365teams|theme|https://github.com/catalyst/moodle-theme_boost_o365teams.git"
    
    # Local plugins
    "cohort_profile|local|https://github.com/catalyst/moodle-local_cohort_profile.git"
    "o365|local|https://github.com/catalyst/moodle-local_o365.git"
    "office365|local|https://github.com/catalyst/moodle-local_office365.git"
    "reminders|local|https://github.com/catalyst/moodle-local_reminders.git"
)

# Function to install a plugin
install_plugin() {
    local plugin_name=$1
    local plugin_type=$2
    local repo_url=$3
    local target_dir="${WORKDIR}/${plugin_type}/${plugin_name}"
    
    echo "Installing ${plugin_type}/${plugin_name}..."
    
    # Skip if already installed
    if [ -d "$target_dir" ]; then
        echo "  Plugin ${plugin_name} already exists, skipping..."
        return
    fi
    
    # Create directory if it doesn't exist
    mkdir -p "${WORKDIR}/${plugin_type}"
    
    # Clone repository
    if git clone --depth 1 "$repo_url" "$target_dir" 2>/dev/null; then
        echo "  Successfully installed ${plugin_name}"
    else
        echo "  Warning: Failed to install ${plugin_name} from ${repo_url}"
        echo "  You may need to install it manually or update the repository URL"
        # Create empty directory as placeholder
        mkdir -p "$target_dir"
    fi
    
    # Set proper permissions
    chown -R www-data:www-data "$target_dir"
    chmod -R 755 "$target_dir"
}

# Install all plugins
for plugin_info in "${PLUGINS[@]}"; do
    IFS='|' read -r plugin_name plugin_type repo_url <<< "$plugin_info"
    install_plugin "$plugin_name" "$plugin_type" "$repo_url"
done

echo "Plugin installation completed!"
