#!/bin/bash
. "$(dirname "$0")/../../lib/common.sh"

here="$(cd "$(dirname "$0")" && pwd)"
dir="/Library/Application Support/agent-machine"
label="com.agent-machine.screen-sharing-tailnet-only"

# Only root may change what the root job runs.
root_only() { [ "$(/usr/bin/stat -f %Su "$1")" = root ] && [ -z "$(/usr/bin/find "$1" -maxdepth 0 -perm -022)" ]; }

if [ -d "$dir" ] && root_only "$dir"; then
  for pair in pf-rules.conf:pf-screen-sharing.conf pf-watchdog.sh:pf-screen-sharing-watchdog.sh; do
    src="$here/${pair%%:*}" dst="$dir/${pair#*:}"
    if [ ! -f "$dst" ]; then
      miss "$dst is not installed"
    elif ! /usr/bin/cmp -s "$src" "$dst"; then
      miss "$dst differs from the repo's ${pair%%:*}"
    elif ! root_only "$dst"; then
      miss "$dst can be changed by someone other than root"
    else
      ok "$dst matches the repo"
    fi
  done
elif [ -d "$dir" ]; then
  miss "$dir can be changed by someone other than root"
else
  miss "$dir is not installed"
fi

if /bin/launchctl print "system/$label" >/dev/null 2>&1; then
  ok "LaunchDaemon $label is loaded"
else
  miss "LaunchDaemon $label is not loaded"
fi

# The behaviour itself, with no root needed. A connection to this Mac's own LAN address comes
# from that address, so the rule must refuse it; one to the tailnet address must get through.
# Probing the tailnet side too means "refused" cannot just mean Screen Sharing is off.
lan_if=$(/sbin/route -n get default 2>/dev/null | /usr/bin/awk '/interface:/ {print $2}')
lan_ip=$(/usr/sbin/ipconfig getifaddr "$lan_if" 2>/dev/null || true)
ts_ip="${TS_IP:-}"
if [ -z "$ts_ip" ]; then
  blocked "TS_IP is not set in $SERVER_ENV, so the tailnet side cannot be probed — run join-tailnet"
elif /usr/bin/nc -z -G 3 "$ts_ip" 5900 >/dev/null 2>&1; then
  ok "Screen Sharing answers on the tailnet address $ts_ip"
else
  miss "Screen Sharing does not answer on the tailnet address $ts_ip"
fi
case "$lan_ip" in
  "")      skip "no LAN address on the default route, so there is no LAN side to probe" ;;
  100.*)   skip "the default route is not a LAN ($lan_ip), so there is no LAN side to probe" ;;
  *)
    if /usr/bin/nc -z -G 3 "$lan_ip" 5900 >/dev/null 2>&1; then
      miss "Screen Sharing answers on the LAN address $lan_ip"
    else
      ok "Screen Sharing refuses the LAN address $lan_ip"
    fi ;;
esac

verify_result
