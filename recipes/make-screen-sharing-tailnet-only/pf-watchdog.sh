#!/bin/sh
# Run as root by the LaunchDaemon com.agent-machine.screen-sharing-tailnet-only, at boot and every
# 60 seconds. Installed by the agent-machine cookbook, recipe make-screen-sharing-tailnet-only.
#
# Keeps two things true, and does nothing while both are:
# - The rules are loaded in their anchor. macOS loads /etc/pf.conf at boot, but not these.
# - pf is on. /etc/pf.conf says each component that uses pf switches it on itself, with -E.
anchor="com.apple/900.agent-machine"
rules="/Library/Application Support/agent-machine/pf-screen-sharing.conf"

if [ -z "$(/sbin/pfctl -a "$anchor" -s rules 2>/dev/null)" ]; then
  /sbin/pfctl -a "$anchor" -f "$rules" 2>/dev/null \
    && echo "$(/bin/date -u +%Y-%m-%dT%H:%M:%SZ) loaded the rules into $anchor"
fi

if ! /sbin/pfctl -s info 2>/dev/null | /usr/bin/grep -q '^Status: Enabled'; then
  /sbin/pfctl -E >/dev/null 2>&1 \
    && echo "$(/bin/date -u +%Y-%m-%dT%H:%M:%SZ) switched pf on"
fi
exit 0
