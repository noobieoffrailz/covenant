#!/bin/sh
# Prints the password of one item in 1Password's Fleet vault: fleet.sh "<item>"
# Not op://, which doesn't allow item names like "NUT: Pie"
# Minion uses a service account that only sees this vault. Other Macs use Touch ID
PATH="/opt/homebrew/bin:/usr/bin:$PATH"
token="$HOME/.config/op/fleet-token"
if [ -r "$token" ]; then
    OP_SERVICE_ACCOUNT_TOKEN="$(cat "$token")"
    export OP_SERVICE_ACCOUNT_TOKEN
fi
item="$(op item get "$1" --vault Fleet --fields label=password --format json --reveal)" || exit 1
printf '%s' "$item" | jq -er .value
