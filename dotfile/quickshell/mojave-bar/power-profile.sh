#!/usr/bin/env bash
set -uo pipefail

NIRI_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/niri"
OVERRIDE_FILE="$NIRI_DIR/power-profile.kdl"
KITTY_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/kitty"
KITTY_OVERRIDE_FILE="$KITTY_DIR/power-profile-theme.conf"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/mojave-bar"
LAST_ACTIVE_FILE="$STATE_DIR/last-active-profile"

ACPI_PROFILE_PATH="/sys/firmware/acpi/platform_profile"
ACPI_CHOICES_PATH="/sys/firmware/acpi/platform_profile_choices"
CPU_EPP_PATH="/sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference"
CPU_EPP_CHOICES_PATH="/sys/devices/system/cpu/cpu0/cpufreq/energy_performance_available_preferences"

read_sysfs() {
    local path="$1"
    if [[ -r "$path" ]]; then
        tr -d '\n\r' <"$path" 2>/dev/null || true
    fi
}

get_current_profile() {
    if [[ -f "$OVERRIDE_FILE" ]]; then
        local parsed
        parsed="$(sed -n 's|^// profile: \([a-z-]*\).*|\1|p' "$OVERRIDE_FILE" | head -n1)"
        case "$parsed" in
            power-saver|balanced|performance)
                printf '%s\n' "$parsed"
                return
                ;;
        esac
        if grep -q 'blur {' "$OVERRIDE_FILE" 2>/dev/null; then
            printf 'power-saver\n'
            return
        fi
    fi

    if command -v powerprofilesctl >/dev/null 2>&1; then
        local ppd
        if ppd="$(powerprofilesctl get 2>/dev/null)"; then
            case "$ppd" in
                power-saver|balanced|performance)
                    printf '%s\n' "$ppd"
                    return
                    ;;
            esac
        fi
    fi

    local acpi
    acpi="$(read_sysfs "$ACPI_PROFILE_PATH")"
    case "$acpi" in
        low-power)
            printf 'power-saver\n'
            return
            ;;
        balanced)
            printf 'balanced\n'
            return
            ;;
        performance)
            printf 'performance\n'
            return
            ;;
    esac

    printf 'balanced\n'
}

print_status() {
    local profile effects platform epp
    profile="$(get_current_profile)"
    if [[ "$profile" == "power-saver" ]]; then
        effects="false"
    else
        effects="true"
    fi
    platform="$(read_sysfs "$ACPI_PROFILE_PATH")"
    epp="$(read_sysfs "$CPU_EPP_PATH")"
    printf '{"profile":"%s","effects":%s,"platform":"%s","epp":"%s"}\n' \
        "$profile" "$effects" "$platform" "$epp"
}

write_override_file() {
    local profile="$1"
    local tmp_file="$OVERRIDE_FILE.tmp.$$"

    if [[ "$profile" == "power-saver" ]]; then
        cat >"$tmp_file" <<'EOF'
// Managed by mojave-bar power profile switcher
// profile: power-saver

animations {
    off
}

blur {
    off
}

layout {
    shadow {
        off
    }
}

overview {
    workspace-shadow {
        off
    }
}

window-rule {
    opacity 1.0
    draw-border-with-background true
    background-effect {
        blur false
    }
    shadow {
        off
    }
}

layer-rule {
    background-effect {
        blur false
    }
    shadow {
        off
    }
}
EOF
    else
        cat >"$tmp_file" <<EOF
// Managed by mojave-bar power profile switcher
// profile: $profile
EOF
    fi

    mv -f "$tmp_file" "$OVERRIDE_FILE"
}

sync_kitty_profile() {
    local profile="$1"
    if [[ ! -d "$KITTY_DIR" ]] && ! command -v kitty >/dev/null 2>&1; then
        return
    fi

    mkdir -p "$KITTY_DIR"
    local tmp_file="$KITTY_OVERRIDE_FILE.tmp.$$"

    if [[ "$profile" == "power-saver" ]]; then
        cat >"$tmp_file" <<'EOF'
# Managed by mojave-bar power profile switcher
# profile: power-saver
dynamic_background_opacity yes
background_opacity 1.0
background_blur 0
EOF
    else
        cat >"$tmp_file" <<EOF
# Managed by mojave-bar power profile switcher
# profile: $profile
dynamic_background_opacity yes
background_opacity 0.85
background_blur 15
EOF
    fi

    mv -f "$tmp_file" "$KITTY_OVERRIDE_FILE"

    if command -v pkill >/dev/null 2>&1; then
        pkill -USR1 -x kitty >/dev/null 2>&1 || true
        pkill -USR1 -x .kitty-wrapped >/dev/null 2>&1 || true
    fi
}

sync_system_power_profile() {
    local profile="$1"

    if command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl get >/dev/null 2>&1; then
        powerprofilesctl set "$profile" >/dev/null 2>&1 || true
        return
    fi

    local acpi_prof epp_pref
    case "$profile" in
        power-saver)
            acpi_prof="low-power"
            epp_pref="power"
            ;;
        balanced)
            acpi_prof="balanced"
            epp_pref="balance_power"
            ;;
        performance)
            acpi_prof="performance"
            epp_pref="performance"
            ;;
        *)
            return
            ;;
    esac

    if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        sudo -n sh -c '
            acpi_prof="$1"
            epp_pref="$2"
            if [ -w /sys/firmware/acpi/platform_profile ] && [ -r /sys/firmware/acpi/platform_profile_choices ]; then
                if grep -qw -- "$acpi_prof" /sys/firmware/acpi/platform_profile_choices 2>/dev/null; then
                    printf "%s" "$acpi_prof" > /sys/firmware/acpi/platform_profile 2>/dev/null || true
                fi
            fi
            if [ -r /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_available_preferences ]; then
                if grep -qw -- "$epp_pref" /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_available_preferences 2>/dev/null; then
                    for f in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
                        [ -w "$f" ] && printf "%s" "$epp_pref" > "$f" 2>/dev/null || true
                    done
                fi
            fi
        ' _ "$acpi_prof" "$epp_pref" >/dev/null 2>&1 || true
    fi
}

set_profile() {
    local profile="${1:-}"
    case "$profile" in
        power-saver|balanced|performance) ;;
        *)
            echo "Invalid profile: $profile (expected power-saver, balanced, or performance)" >&2
            exit 1
            ;;
    esac

    mkdir -p "$NIRI_DIR" "$STATE_DIR"

    if [[ "$profile" == "balanced" || "$profile" == "performance" ]]; then
        printf '%s\n' "$profile" >"$LAST_ACTIVE_FILE"
    fi

    write_override_file "$profile"

    if command -v niri >/dev/null 2>&1; then
        niri msg action load-config-file >/dev/null 2>&1 || true
    fi

    sync_kitty_profile "$profile"
    sync_system_power_profile "$profile"
    print_status
}

toggle_profile() {
    local current target
    current="$(get_current_profile)"
    if [[ "$current" == "power-saver" ]]; then
        target="balanced"
        if [[ -r "$LAST_ACTIVE_FILE" ]]; then
            local saved
            saved="$(tr -d '\n\r' <"$LAST_ACTIVE_FILE" 2>/dev/null || true)"
            if [[ "$saved" == "balanced" || "$saved" == "performance" ]]; then
                target="$saved"
            fi
        fi
        set_profile "$target"
    else
        mkdir -p "$STATE_DIR"
        printf '%s\n' "$current" >"$LAST_ACTIVE_FILE"
        set_profile "power-saver"
    fi
}

cycle_profile() {
    local current next
    current="$(get_current_profile)"
    case "$current" in
        balanced) next="power-saver" ;;
        power-saver) next="performance" ;;
        performance) next="balanced" ;;
        *) next="balanced" ;;
    esac
    set_profile "$next"
}

cmd="${1:-status}"
case "$cmd" in
    status)
        print_status
        ;;
    set)
        if [[ $# -lt 2 ]]; then
            echo "Usage: $0 set <power-saver|balanced|performance>" >&2
            exit 1
        fi
        set_profile "$2"
        ;;
    toggle)
        toggle_profile
        ;;
    cycle)
        cycle_profile
        ;;
    *)
        echo "Usage: $0 {status|set <profile>|toggle|cycle}" >&2
        exit 1
        ;;
esac
