#!/bin/bash

# ─────────────────────────────────────────────
#  toggle_displays.sh
#  Self-learning displayplacer layout toggler with profiles.
#  Each profile stores its own A/B config pair per monitor set.
#
#  Usage:
#    ./toggle_displays.sh                          — toggle active profile
#    ./toggle_displays.sh --profile <name>         — switch to profile and toggle
#    ./toggle_displays.sh --profile <name> --reset — re-learn a profile
#    ./toggle_displays.sh --reset                  — re-learn active profile
#    ./toggle_displays.sh --list                   — show all saved profiles
# ─────────────────────────────────────────────

CONFIG_DIR="$HOME/.config/displayplacer"
mkdir -p "$CONFIG_DIR"

# MacBook native standalone params — needed to cleanly break mirrors
MACBOOK_NATIVE="res:1512x982 hz:120 color_depth:8 enabled:true scaling:on"

# ── Parse arguments ───────────────────────────────────────────────────────

profile=""
do_reset=false
do_list=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --profile) profile="$2"; shift 2 ;;
        --reset)   do_reset=true; shift ;;
        --list)    do_list=true; shift ;;
        --*) shift ;;
        reset:*)
            profile="${1#reset:}"
            do_reset=true
            shift ;;
        *) [[ -z "$profile" ]] && profile="$1"; shift ;;
    esac
done

# ── Get current display state ─────────────────────────────────────────────

raw=$(displayplacer list 2>/dev/null)

if [[ -z "$raw" ]]; then
    echo "Could not detect any monitors. Is displayplacer installed?"
    exit 1
fi

current_cmd=$(echo "$raw" | grep '^displayplacer ' | tail -n 1 | sed 's/^displayplacer //')

# Use serial IDs for setup_key — stable across mirroring changes unlike persistent IDs
setup_key=$(echo "$raw" \
    | grep 'Serial screen id:' \
    | awk '{print $4}' \
    | sort \
    | tr '\n' '_' \
    | sed 's/_$//')

MACBOOK_ID=$(echo "$raw" | awk '
    /Persistent screen id:/ { last_id = $4 }
    /MacBook built in screen/ { print last_id; exit }
')

if [[ -z "$setup_key" ]]; then
    echo "Could not identify monitors."
    exit 1
fi

# ── Resolve active profile ────────────────────────────────────────────────

active_profile_file="$CONFIG_DIR/${setup_key}_active_profile.txt"

if [[ -n "$profile" ]]; then
    # User specified a profile — make it active
    echo "$profile" > "$active_profile_file"
else
    # Use last active profile, defaulting to "default"
    profile=$(cat "$active_profile_file" 2>/dev/null)
    profile="${profile:-default}"
fi

config_a="$CONFIG_DIR/${setup_key}_${profile}_A.txt"
config_b="$CONFIG_DIR/${setup_key}_${profile}_B.txt"
state_file="$CONFIG_DIR/${setup_key}_${profile}_last.txt"

# ── --list ────────────────────────────────────────────────────────────────

if $do_list; then
    echo "─── Saved Profiles for current monitor set ───"
    active=$(cat "$active_profile_file" 2>/dev/null || echo "default")
    found=false
    for f in "$CONFIG_DIR/${setup_key}_"*"_A.txt"; do
        [[ -f "$f" ]] || continue
        found=true
        # Extract profile name from filename
        fname=$(basename "$f")
        pname="${fname#${setup_key}_}"
        pname="${pname%_A.txt}"
        marker=""
        [[ "$pname" == "$active" ]] && marker=" (active)"
        echo ""
        echo "  Profile: $pname$marker"
        echo "    A: $(cat "$f")"
        bfile="$CONFIG_DIR/${setup_key}_${pname}_B.txt"
        [[ -f "$bfile" ]] \
            && echo "    B: $(cat "$bfile")" \
            || echo "    B: (not yet saved)"
    done
    if ! $found; then
        echo "  No profiles saved for current monitor set."
    fi
    exit 0
fi

# ── --reset ───────────────────────────────────────────────────────────────

if $do_reset; then
    rm -f "$config_a" "$config_b" "$state_file"
    echo "Reset profile '$profile'. Run again to re-learn."
    exit 0
fi

# ── Break mirrors before switching ────────────────────────────────────────

break_mirrors() {
    local config="$1"
    local expanded secondary_origin

    expanded=$(echo "$config" | sed -E 's/id:([A-Za-z0-9-]+)\+([A-Za-z0-9-]+)( [^"]+)/id:\1\3" "id:\2\3/g')

    if [[ -n "$MACBOOK_ID" ]]; then
        expanded=$(echo "$expanded" | sed -E "s/(id:${MACBOOK_ID}) res:[^ ]+ hz:[^ ]+ color_depth:[^ ]+ enabled:[^ ]+ scaling:[^ ]+/\1 ${MACBOOK_NATIVE}/g")
        secondary_origin=$(echo "$expanded" | grep -oE 'origin:\([^)]+\)' | grep -v 'origin:(0,0)' | head -1)
        if [[ -n "$secondary_origin" ]]; then
            expanded=$(echo "$expanded" | sed -E "s/(id:${MACBOOK_ID} res:[^ ]+ hz:[^ ]+ color_depth:[^ ]+ enabled:[^ ]+ scaling:[^ ]+) origin:\([^)]+\)/\1 ${secondary_origin}/")
        fi
    fi

    eval "displayplacer $expanded" 2>/dev/null || true
    sleep 1
}

# ── Auto-learn flow ───────────────────────────────────────────────────────

if [[ ! -f "$config_a" ]]; then
    echo "$current_cmd" > "$config_a"
    echo "Profile '$profile': saved current layout as Config A."
    echo "Arrange your displays differently, then run again to save Config B."
    exit 0
fi

if [[ ! -f "$config_b" ]]; then
    saved_a=$(cat "$config_a")
    if [[ "$current_cmd" == "$saved_a" ]]; then
        echo "Profile '$profile': current layout matches Config A. Arrange displays differently, then run again to save Config B."
        exit 0
    fi
    echo "$current_cmd" > "$config_b"
    echo "Profile '$profile': saved current layout as Config B. Toggling is now active."
    exit 0
fi

# ── Toggle ────────────────────────────────────────────────────────────────

saved_a=$(cat "$config_a")
saved_b=$(cat "$config_b")
last=$(cat "$state_file" 2>/dev/null)

if [[ "$last" == "A" ]]; then
    echo "[$profile] Applying Config B..."
    break_mirrors "$saved_b"
    eval "displayplacer $saved_b"
    echo "B" > "$state_file"
else
    echo "[$profile] Applying Config A..."
    break_mirrors "$saved_a"
    eval "displayplacer $saved_a"
    echo "A" > "$state_file"
fi
