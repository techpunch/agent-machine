# Backlog of Features

## Implement something like this after we get sub vms sorted out

"My dev machine restarts for updates about once a week, and the worst part was always reopening a dozen Claude Code sessions by hand and trying to remember what each one was doing. Now I name every session with claude -n or /rename, and I added SessionStart and SessionEnd hooks that write each session's id, name, and directory to a file that a small script reads on boot to resume them all. After my last restart, all 19 sessions were back in about 30 seconds."

– Will Laves, works on Data Engineering at Anthropic

Note: herdr does this natively. After a restart it restores the layout and, once you attach, resumes
each Claude Code and Codex pane with `claude --resume <id>` or `codex resume <id>` — no hooks or boot
script to maintain. So the herdr trial in
[`docs/host-agent-design.md`](docs/host-agent-design.md#herdr-the-one-that-passes-on-paper) is the
first way to get this. If herdr does not pass it and the grid stays tmux, the approach above is the
fallback: session hooks inside the sandbox writing each session's id, name and directory, and a
script `agents` runs to resume them.

## Package it as a Claude Code plugin or skill

Today you clone the repo and run `/setup` inside it. A plugin would bundle the same pieces — the
`/setup`, `/cookbook`, `/cook` and `/update` commands, the guidance in `CLAUDE.md`, and `bin/cookbook`
with the recipes — so it installs into Claude Code instead of being cloned.

The hard part is the self-correcting loop. When a run fails, the agent fixes the cookbook and commits
the fix, so the next server gets it. An installed plugin is not a git checkout, so that fix has nowhere
to go. Settle that first: for example, the plugin clones the repo on first run and drives that clone,
or fixes become pull requests. Check Claude Code's current plugin and skill docs for the packaging
format rather than writing it from memory.

## Watch the host for signs of compromise

Wanted: the host notices when it has been broken into, and tells a human. This is about the host Mac,
not the sandbox. The host holds the tokens and runs as an admin user, so a compromise there is the
one that matters.

The check must be general. It looks for what any intruder has to do on a Mac, not for one known piece
of malware. An attacker who gets in wants to keep access, get more privilege, run code, and take
something or use the machine. Each of those leaves changes that a read-only scan can see. On an agent
host, the likely prize is the tokens and SSH keys, not the CPU.

### Why now

In 2026 Ben Thompson's agent Mac was taken over
([Stratechery, 5 October 2026](https://stratechery.com/2026/apple-and-a-hackers-future/)). Like these
servers, it was an always-on Mac Mini running only Claude and Codex, with Screen Sharing on. His
Claude Code session noticed by chance, when it restarted a monitor. The intruder had edited a shell
startup file that every shell runs, and given the account admin rights without a password. The
payload was a crypto-miner, but the startup-file edit and the passwordless admin rights would look
the same for any payload.

The likely way in was CVE-2026-65400: anyone who could reach Screen Sharing on port 5900 could skip
the login. Apple fixed it in August 2026 (Tahoe 26.6.1, Sequoia 15.7.9, Sonoma 14.8.9, and Golden Gate
27). NCSC-NL reported takeovers of Macs whose port 5900 was reachable from the internet
([Bitdefender](https://www.bitdefender.com/en-us/blog/hotforsecurity/macos-screen-sharing-flaw-exploited-crypto-miner-hack)).
Two lessons apply here whatever the payload: a host can be compromised with no mistake by the agents,
and an unpatched host stays exposed. [`make-updates-manual`](recipes/make-updates-manual/recipe.md)
keeps installs manual on purpose, so a server can sit unpatched until a human acts.

### What to check

Group the checks by what an intruder must do, so a new kind of attack still trips one of them.
Everything is compared against a baseline that provisioning records. The report shows what changed,
not everything that exists.

1. Keeping access (persistence): LaunchDaemons and LaunchAgents in every location, login items and
   background items, cron and `periodic`, shell startup files for every user and system-wide
   (`/etc/zshenv`, `/etc/zprofile`, `/etc/profile`, and the rest), SSH `authorized_keys`, new local
   users, and configuration profiles. Include the agent tools on the host: Claude Code and Codex
   hooks, MCP servers and plugins all run code.
2. More privilege: `NOPASSWD` or other new lines in `/etc/sudoers` and `/etc/sudoers.d/`, changes to
   the admin group, and new setuid files.
3. Weaker defences: SIP, Gatekeeper, XProtect and the firewall still on and current, firewall
   exceptions unchanged, and no new TCC grants such as Full Disk Access or Accessibility.
4. Running code that should not be there: unsigned or ad-hoc-signed processes, binaries run from
   `/tmp`, `/var/tmp`, `/Users/Shared` or hidden paths, and long-running processes using a lot of CPU.
5. Exposure: the macOS build is at or past the fix for every known actively exploited bug, and the
   listening ports are only the expected ones. Screen Sharing answers only on the tailnet
   (`make-screen-sharing-tailnet-only`); check that its pf rule is still loaded. SSH also answers on
   the local network, on purpose. Check from outside the tailnet too.
6. Access record: logins and Screen Sharing sessions from the Unified Log, and `sudo` use. A login
   no one can account for is a finding even if nothing else changed.
7. Network: outbound connections to hosts that are not in the expected set.

Files with impossible dates (such as 1970) or changed while no one was working are a signal, but a
weak one. Do not build the check around one payload's details.

### How it runs

A LaunchDaemon on a timer, as root, because sudoers and other users' files need it. It writes a dated
report to `~/.agent-machine/` and alerts only when something changed. The alert must reach a human,
not only a log: a notification on the laptop over Tailscale, an email, or a message that the next
Claude Code session reads first. Decide which.

This fits as a recipe that records the baseline and installs the watcher. Its verify checks that the
daemon is loaded and the last report is recent. The scan is not the recipe, because "nothing found"
goes stale. When the cookbook itself changes the host, it must update the baseline, or every run will
raise a false alarm.

The watcher runs on the machine it is guarding. A root intruder can disable or lie to it. So treat a
missing report as an alarm, and keep the baseline somewhere the host cannot change, such as the laptop.

If it finds a real compromise, treat root access as a full breach. Erase and reinstall macOS, and
rotate every token and SSH key from a clean device. The cookbook makes reinstalling cheap, so the
recovery runbook belongs in the same item.

### Look up before building

- Existing tools that already cover most of this, so the cookbook wraps one rather than rebuilds it:
  osquery (scheduled queries with a diff of results), Objective-See's KnockKnock and BlockBlock
  (persistence; check for a headless mode), and Santa (allowlisting). Pick by whether it runs headless
  and how it alerts.
- What the Unified Log records for an SSH login and a `sudo`, so a report can list them. A Screen
  Sharing login is known: `screensharingd` logs `Authentication: SUCCEEDED :: User Name: <user> ::
  Viewer Address: <ip> :: Type: RSA-SRP`. Huntress reports that a CVE-2026-65400 session shows as
  type `SRP`, not `RSA-SRP`, with user `root` or none, in the Endpoint Security attach event
  ([Huntress](https://www.huntress.com/blog/macos-screen-sharing-rce-patched)). Whether the exploit
  also writes the `screensharingd` line above is not known.
- Whether `xprotect` on macOS 27 can scan a path, and what it reports.
- NCSC-NL's own advisory ([NCSC-2026-0280](https://advisories.ncsc.nl/2026/ncsc-2026-0280.html)),
  which was not read for this entry.
