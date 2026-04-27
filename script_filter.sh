#!/bin/bash
export PATH="/opt/homebrew/bin:$PATH"

CONFIG_DIR="$HOME/.config/displayplacer"
raw=$(displayplacer list 2>/dev/null)
setup_key=$(echo "$raw" | grep 'Serial screen id:' | awk '{print $4}' | sort | tr '\n' '_' | sed 's/_$//')
active=$(cat "$CONFIG_DIR/${setup_key}_active_profile.txt" 2>/dev/null || echo "default")
query="$1"

items=""

# List existing profiles, filtered by query if provided
for f in "$CONFIG_DIR/${setup_key}_"*"_A.txt"; do
    [[ -f "$f" ]] || continue
    fname=$(basename "$f")
    pname="${fname#${setup_key}_}"
    pname="${pname%_A.txt}"
    [[ -n "$query" && "$pname" != *"$query"* ]] && continue

    if [[ ! -f "$CONFIG_DIR/${setup_key}_${pname}_B.txt" ]]; then
        # Mid-learn: only Config A saved
        items="$items{\"title\":\"$pname\",\"subtitle\":\"Save Config B (arrange displays first)\",\"arg\":\"$pname\",\"mods\":{\"cmd\":{\"subtitle\":\"Reset '$pname' and re-learn\",\"arg\":\"reset:$pname\"}}},"
    else
        # Fully learned: toggle normally, cmd+enter to reset
        subtitle="Toggle $pname"
        [[ "$pname" == "$active" ]] && subtitle="Toggle $pname (active)"
        items="$items{\"title\":\"$pname\",\"subtitle\":\"$subtitle\",\"arg\":\"$pname\",\"mods\":{\"cmd\":{\"subtitle\":\"Reset '$pname' and re-learn\",\"arg\":\"reset:$pname\"}}},"
    fi
done

# If query doesn't match any existing profile, offer to create it
if [[ -n "$query" && ! -f "$CONFIG_DIR/${setup_key}_${query}_A.txt" ]]; then
    items="$items{\"title\":\"Save as '$query'\",\"subtitle\":\"Save current layout as Config A for new profile\",\"arg\":\"$query\"},"
fi

items="${items%,}"
echo "{\"items\":[$items]}"
