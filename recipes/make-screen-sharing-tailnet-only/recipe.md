---
name: make-screen-sharing-tailnet-only
summary: Let Screen Sharing and Remote Management answer only over the tailnet, not on the local network.
requires: [make-remote-accessible, join-tailnet]
root: yes
verify_root: no
gates: none
---

Screen Sharing listens on every network interface, and the macOS firewall lets it through. So
without this recipe, any device on the server's local network can reach port 5900: a guest's
laptop, a TV, a hacked smart plug. The tailnet policy does not help here, because it only governs
traffic that comes over Tailscale. This recipe makes Screen Sharing (5900) and Remote Management
(3283) refuse every source except tailnet addresses and the Mac's own loopback.

The macOS application firewall cannot do this. It allows or blocks an app, not a source address.
pf, the packet filter built into macOS, can.

## What it installs

- `pf-rules.conf` from this folder, as `/Library/Application Support/agent-machine/pf-screen-sharing.conf`.
  One table and one rule: refuse TCP and UDP to ports 3283 and 5900 from any address outside
  100.64.0.0/10 and fd7a:115c:a1e0::/48 (the ranges Tailscale assigns) and loopback.
- `pf-watchdog.sh` from this folder, as `.../pf-screen-sharing-watchdog.sh`.
- The LaunchDaemon `com.agent-machine.screen-sharing-tailnet-only`. It runs the watchdog as root at
  boot and every 60 seconds. The watchdog loads the rules if their anchor is empty, and switches pf
  on if it is off. It writes a line to `/var/log/agent-machine-pf.log` only when it has to act. A
  line there after boot is expected; one at any other time means something removed the rules or
  switched pf off.

For about the first minute after boot, the rule is not in force. Screen Sharing is started on
demand by launchd, which opens its port early in boot. LaunchDaemons from `/Library`, like this
one, start later. On an M4 Mac mini rebooting into an update from 27.2.1 to 27.3, the Wi-Fi had
its LAN address 13 seconds after boot, and the watchdog first ran 67 seconds after boot. So
Screen Sharing was open to the local network for about 54 seconds. The watchdog log showed one
line each for loading the rules and switching pf on, both at that first run. After that boot, the
rule, the LaunchDaemon and `/etc/pf.conf` were all unchanged by the update, and verify passed.

The installed copies are root-owned. The repo can be written by the admin user and by anything
that runs as them, so a root job that ran the repo's own files would give them root.

The rules go into the anchor `com.apple/900.agent-machine`. An anchor is a named slot for rules.
The main ruleset in `/etc/pf.conf` contains `anchor "com.apple/*"`, which runs every anchor attached
directly under `com.apple` (`man pf.conf`). So this needs no edit to `/etc/pf.conf`, which macOS
owns. That file says macOS loads it at boot but never switches pf on: each component that uses pf
switches it on itself with `pfctl -E`. That is the watchdog's second job.

## What it does not cover

- SSH (22). It stays open on the local network on purpose: if Tailscale breaks, it is the way back
  in without a keyboard and monitor. That is reasonable only once SSH takes keys only, which is
  [`make-ssh-keys-only`](../make-ssh-keys-only/recipe.md).
- Other listeners. Kerberos (88), AirPlay (5000, 7000) and Continuity also listen on every
  interface. This recipe leaves them alone.

## Proving it

Verify proves it from the server, with no root. It connects to port 5900 on the server's own LAN
address, and that connection comes from the LAN address, so the rule must refuse it. It also
connects to the tailnet address, which must get through. That second check also catches a lockout,
and it means "refused" cannot just mean Screen Sharing is off.

Verify's probe runs over loopback, not the network, so test once from another device. Any laptop
or phone on the same local network will do. Switch Tailscale off on it first, so the connection
can only go over the local network. From a Mac:

```
nc -z -G 3 <lan-ip> 22      # must print "... succeeded!": the device reaches the server over the LAN
nc -z -G 3 <lan-ip> 5900    # must print nothing: macOS nc is silent when it cannot connect
```

The first line is the control. If it fails too, the device is not on the server's LAN, and the
second line proves nothing. On Windows, `Test-NetConnection <lan-ip> -Port 5900` in PowerShell
must report `TcpTestSucceeded : False`. On a phone, a VNC app pointed at `<lan-ip>` must fail.
The server's LAN address is `ipconfig getifaddr en0` or `en1` on the server. Then, with Tailscale
back on, `open vnc://<slug>` must still connect.

To see the rules as pf has them: `sudo pfctl -a com.apple/900.agent-machine -s rules`.

## Undoing it

```
sudo launchctl bootout system/com.agent-machine.screen-sharing-tailnet-only
sudo rm /Library/LaunchDaemons/com.agent-machine.screen-sharing-tailnet-only.plist
sudo pfctl -a com.apple/900.agent-machine -F all
```

pf stays on after this, with no rules of ours, which changes nothing. A reboot switches it off.
