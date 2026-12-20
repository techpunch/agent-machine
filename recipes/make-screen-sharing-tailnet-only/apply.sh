#!/bin/bash
. "$(dirname "$0")/../../lib/common.sh"
need_root

here="$(cd "$(dirname "$0")" && pwd)"
dir="/Library/Application Support/agent-machine"
rules="$dir/pf-screen-sharing.conf"
watchdog="$dir/pf-screen-sharing-watchdog.sh"
label="com.agent-machine.screen-sharing-tailnet-only"
plist="/Library/LaunchDaemons/$label.plist"
anchor="com.apple/900.agent-machine"

# Root-owned copies, not the repo files. launchd runs the watchdog as root, and the repo can be
# written by the admin user and by anything running as them. Running a file from there as root
# would give root to whatever can edit the repo.
/usr/bin/install -d -o root -g wheel -m 755 "$dir"
/usr/bin/install -o root -g wheel -m 644 "$here/pf-rules.conf" "$rules"
/usr/bin/install -o root -g wheel -m 755 "$here/pf-watchdog.sh" "$watchdog"
ok "installed the rules and the watchdog in $dir"

# Load now, not only from the watchdog: it loads the rules only into an empty anchor, so a
# changed rules file would otherwise not take effect until the next reboot.
out=$(/sbin/pfctl -a "$anchor" -f "$rules" 2>&1) || die "pfctl could not load $rules: $out"
ok "rules loaded into pf anchor $anchor"

cat >"$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array>
    <string>$watchdog</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>StartInterval</key><integer>60</integer>
  <key>StandardOutPath</key><string>/var/log/agent-machine-pf.log</string>
  <key>StandardErrorPath</key><string>/var/log/agent-machine-pf.log</string>
</dict>
</plist>
PLIST
/usr/sbin/chown root:wheel "$plist"
/bin/chmod 644 "$plist"
/bin/launchctl bootout "system/$label" 2>/dev/null || true
/bin/launchctl bootstrap system "$plist"
ok "LaunchDaemon $label loaded"

# Once by hand, so pf is on before the driver runs verify; launchd's first run may not have
# happened yet.
"$watchdog"
if /sbin/pfctl -s info 2>/dev/null | /usr/bin/grep -q '^Status: Enabled'; then
  ok "pf is on"
else
  die "pf is still off after the watchdog ran"
fi
