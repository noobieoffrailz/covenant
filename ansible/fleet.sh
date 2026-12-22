#!/bin/sh
# Prints one value of an item in 1Password's Fleet vault:
#   fleet.sh "<item>"      its password
#   fleet.sh "<item>" url  its URL
# Not op://, which doesn't allow item names like "NUT: Pie"
# Minion uses a service account that only sees this vault. Other Macs use Touch ID
PATH="/opt/homebrew/bin:/usr/bin:$PATH"
token="$HOME/.config/op/fleet-token"
if [ -r "$token" ]; then
    OP_SERVICE_ACCOUNT_TOKEN="$(cat "$token")"
    export OP_SERVICE_ACCOUNT_TOKEN
fi
item="$(op item get "$1" --vault Fleet --format json --reveal)" || exit 1
if [ "${2:-password}" = url ]; then
    # The website field, or a field of its own named URL
    printf '%s' "$item" | jq -er 'first(.urls[]?.href, (.fields[]? | select((.label // "" | ascii_downcase) == "url") | .value) | select(. != null and . != ""))'
else
    printf '%s' "$item" | jq -er 'first(.fields[]? | select(.label == "password") | .value | select(. != null and . != ""))'
fi
