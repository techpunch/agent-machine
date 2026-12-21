---
name: make-remote-accessible
summary: Enable SSH and Screen Sharing / Remote Management so the server can be driven with no monitor.
requires: [have-server-identity]
needs: [full-disk-access]
root: yes
gates: Full Disk Access for the terminal running the recipe
---

Both remote paths onto the server. SSH is how everything after this gets done; Screen Sharing is the
escape hatch for the GUI-only steps (App Store sign-ins, OAuth browser flows, an installer dialog).

What it enables:

- Remote Login (SSH) via `systemsetup -setremotelogin on`.
- Remote Management via the ARD `kickstart` tool, with full privileges for all users.
- The macOS application firewall. It is on the same recipe because turning on two listeners without
  turning on the firewall is not a state worth being able to reach.

The Full Disk Access gate is the thing that trips people up. On current macOS, `systemsetup
-setremotelogin` fails silently or returns an error unless the process invoking it has Full Disk
Access. If Claude is driving this over an existing SSH session, that means Full Disk Access for
`sshd-keygen-wrapper`; locally in Terminal it means Full Disk Access for Terminal. Verify detects
the failure and apply stops at a gate naming the exact toggle.

Screen Sharing over the public internet is not the plan — `join-tailnet` is what makes these
listeners reachable from anywhere. It does not make them tailnet-only. SSH (22), Screen Sharing
(5900) and Remote Management (3283) listen on every interface, and the application firewall allows
them, so any device on the server's local network can reach them too. Only the router keeps them
off the internet, as long as it forwards none of these ports.
[`make-screen-sharing-tailnet-only`](../make-screen-sharing-tailnet-only/recipe.md) limits Screen
Sharing and Remote Management to the tailnet. SSH stays open on the local network on purpose, as
the way back in if Tailscale breaks.

To use that way back in, be on the same local network and connect by the Bonjour name or the LAN
address, for example `ssh <admin-user>@<LocalHostName>.local`. The tailnet name does not resolve
while Tailscale is down. On a Mac client, a terminal app other than Apple's Terminal needs Local
Network permission (System Settings > Privacy & Security > Local Network). Without it, every
connection to a local address fails with "No route to host", even `ping`. Apple's Terminal is
exempt, and so is anything run as root. On one laptop, Ghostty failed this way while Apple's
Terminal connected. Test this once while Tailscale still works, so you find out before you need
it.

## Proving it

SSH proves itself the first time you use it. Screen Sharing does not, because nothing later in
the cookbook needs it — so it sits untested until the day something does, which is exactly when
you cannot afford to find out. From a Mac on the tailnet:

```
open vnc://<slug>
```

Finder > Go > Connect to Server (Cmd-K) takes the same `vnc://` address. Log in as `ADMIN_USER`
with that account's password — not an Apple Account. You should get the server's desktop. If you
get the lock screen and a second password prompt, that is Screen Sharing locking the session on
disconnect; [`make-screen-sharing-one-password`](../make-screen-sharing-one-password/recipe.md)
stops it.

Before `make-headless`, that desktop is whatever the monitor shows. After it, the resolution
comes from the display dongle, which is the reason the dongle is not optional.
