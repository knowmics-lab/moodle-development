#!/bin/bash
set -e

echo "Installing Moodle plugins..."

WORKDIR="/var/www/html"

# Plugin repository URLs - ALL must be compatible with Moodle 4.5 (2024100710)
# Format: "plugin_name|directory|repo_url" or "plugin_name|directory|repo_url|branch"

PLUGINS=(
    # Activity modules
    "choicegroup|mod|https://github.com/ndunand/moodle-mod_choicegroup.git"
    "reservation|mod|https://github.com/bobopinna/moodle-mod_reservation.git"
    
    # Blocks
    "course_status|blocks|https://bitbucket.org/covuni/moodle-block_course_status.git"
    "qrcode|blocks|https://github.com/learnweb/moodle-block_qrcode.git|v4.5-r1"
    # block_user_cohorts - catalyst repo no longer exists; install manually if needed
    
    # Editor plugins
    "teamsmeeting|lib/editor/atto/plugins|https://github.com/enovation/moodle-atto_teamsmeeting.git"
    
    # Availability conditions
    "ipaddress|availability/condition|https://github.com/LdesignMedia/moodle-availability_ipaddress.git"
    
    # Reports
    "allbackups|admin/report|https://github.com/catalyst/moodle-report_allbackups.git"
    
    # Themes
    "academi|theme|https://github.com/lmsace/academi.git|v4.5"
    
    # Microsoft 365 plugins - use MOODLE_405_STABLE for Moodle 4.5 (2024100710) compatibility
    "oidc|auth|https://github.com/microsoft/moodle-auth_oidc.git|MOODLE_405_STABLE"
    "microsoft|blocks|https://github.com/microsoft/moodle-block_microsoft.git|MOODLE_405_STABLE"
    "office365|repository|https://github.com/microsoft/moodle-repository_office365.git|MOODLE_405_STABLE"
    "oembed|filter|https://github.com/microsoft/moodle-filter_oembed.git|MOODLE_405_STABLE"
    "boost_o365teams|theme|https://github.com/microsoft/moodle-theme_boost_o365teams.git|MOODLE_405_STABLE"
    
    # Local plugins
    "cohort_profile|local|https://github.com/yurinskiy/moodle-local_cohort_profile.git"
    "o365|local|https://github.com/microsoft/moodle-local_o365.git|MOODLE_405_STABLE"
    "office365|local|https://github.com/microsoft/moodle-local_office365.git|MOODLE_405_STABLE"
    "reminders|local|https://github.com/catalyst/moodle-local_reminders.git"
)

# Function to install a plugin
install_plugin() {
    local plugin_name=$1
    local plugin_type=$2
    local repo_url=$3
    local branch="${4:-}"  # Optional branch/tag
    local target_dir="${WORKDIR}/${plugin_type}/${plugin_name}"
    
    echo "Installing ${plugin_type}/${plugin_name}..."
    
    # Skip if already installed
    if [ -d "$target_dir" ]; then
        echo "  Plugin ${plugin_name} already exists, skipping..."
        return
    fi
    
    # Create directory if it doesn't exist
    mkdir -p "${WORKDIR}/${plugin_type}"
    
    # Clone repository (with optional branch)
    local clone_cmd="git clone --depth 1"
    if [ -n "$branch" ]; then
        clone_cmd="$clone_cmd -b $branch"
    fi
    if $clone_cmd "$repo_url" "$target_dir" 2>/dev/null; then
        echo "  Successfully installed ${plugin_name}"
    else
        # Retry without branch if branch specified
        if [ -n "$branch" ]; then
            echo "  Branch $branch not found, trying default..."
            if git clone --depth 1 "$repo_url" "$target_dir" 2>/dev/null; then
                echo "  Successfully installed ${plugin_name} (default branch)"
            else
                echo "  Warning: Failed to install ${plugin_name} from ${repo_url}"
                mkdir -p "$target_dir"
            fi
        else
            echo "  Warning: Failed to install ${plugin_name} from ${repo_url}"
            mkdir -p "$target_dir"
        fi
    fi
    
    # Set proper permissions
    chown -R www-data:www-data "$target_dir"
    chmod -R 755 "$target_dir"
}

# Install all plugins
for plugin_info in "${PLUGINS[@]}"; do
    IFS='|' read -r plugin_name plugin_type repo_url branch <<< "$plugin_info"
    # Skip comments and empty entries
    [[ "$plugin_info" =~ ^[[:space:]]*# ]] && continue
    [[ -z "$plugin_name" || -z "$repo_url" ]] && continue
    install_plugin "$plugin_name" "$plugin_type" "$repo_url" "$branch"
done

echo "Plugin installation completed!"
