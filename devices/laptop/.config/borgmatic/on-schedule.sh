#!/usr/bin/env bash
# Lets one backup a day through: backup.timer tries every hour, and once a run has ended that day, succeeded or failed, the rest are skipped.
# A failure therefore waits for tomorrow rather than notifying every hour; a backup by hand is the way to retry sooner.
# A run stopped before it finished, as by a shutdown, never had its chance, so it doesn't use the day up.
# backup.service runs it as ExecCondition=, where exit 1 skips the run and 255 fails it.
#
#   on-schedule.sh [TIME]   judge TIME, in any form date -d reads, rather than now
set -euo pipefail

STATUS="${XDG_STATE_HOME:-$HOME/.local/state}/backup/status.json"
MIN_BATTERY=30

battery_too_low() {
    local supply
    for supply in /sys/class/power_supply/*; do
        [ "$(cat "$supply/type")" != Battery ] && [ "$(cat "$supply/online" 2>/dev/null)" = 1 ] && return 1
    done
    for supply in /sys/class/power_supply/*; do
        # A wireless mouse or headset reports its battery here too, with scope Device.
        [ "$(cat "$supply/type")" = Battery ] && [ "$(cat "$supply/scope" 2>/dev/null)" != Device ] || continue
        (($(cat "$supply/capacity") <= MIN_BATTERY)) && return 0
    done
    return 1
}

if ! day=$(date -d "${1:-now}" +%F 2>/dev/null); then
    echo "usage: ${0##*/} [TIME]" >&2
    exit 255
fi
midnight=$(date -d "$day" +%s)

# The charge now says nothing about a later time, so only a judgement of now looks at it.
if [ -z "${1:-}" ] && battery_too_low; then
    echo "The battery is at ${MIN_BATTERY}% or less and not charging; skipping this hour." >&2
    exit 1
fi

# A backup by hand, or a mounted archive, holds the repository lock, and a run started now would fail on it and use up the day.
if pgrep -u "$USER" -x 'borg|borgmatic' >/dev/null; then
    echo "borg is already running; skipping this hour." >&2
    exit 1
fi

# Without a readable status file there is no run to have ended today.
last_run=$(jq -r 'select(.state != "interrupted") | .last_run | numbers' "$STATUS" 2>/dev/null) || last_run=""
if ((${last_run:-0} >= midnight)); then
    echo "A backup already ran on $day; skipping until tomorrow." >&2
    exit 1
fi
