# Backlog of Features

## Screen Sharing in should land on the desktop, not a second password

Since the server went to macOS Golden Gate (27), Screen Sharing from a Sequoia laptop asks for the
password twice: once to connect, then again on the server's lock screen. Wanted: one password, from
any client macOS.

The second prompt is most likely the lock screen of the auto-login session, not a fresh login
window. What locks it is not known yet. Idle is ruled out: the HDMI dongle gives a real display,
`displaysleep` is 0 and the screen saver is off, so the 300-second `sysadminctl -screenLock` delay
never fires. That leaves Screen Sharing itself: it locks the session on connect, or it re-locks on
disconnect and the next connect finds it locked. Remote Management is on here
(`ARD_AllLocalUsers = 1`), and lock-on-connect has been reported with it since Sonoma 14.2. Apple does
not document a change in 27. The nearest published candidate is CVE-2026-65400 in the 27 security
notes, a Screen Sharing Server authentication fix "with improved state management" (also in 26.6.1
and 15.7.9). That link is a guess.

A second symptom started at the same time. If the laptop sleeps during a session, it wakes to the
server's lock screen. Sleep drops the connection and the client reconnects, so this is a disconnect
followed by a connect. That points at disconnect. Screen Sharing's `RestoreMachineState` (on by
default) puts the screen back to how it was at connect when you disconnect. So once the session is
locked, it loops: connect to the lock screen, unlock, disconnect, re-locked. Each connect then asks
twice. Golden Gate may have started the loop with a single lock, or it may now lock on every
disconnect. Both fit.

Find the cause before writing the recipe. To see the lock state over SSH, run
`ioreg -n Root -d1 | grep CGSSessionScreenIsLocked`. Confirm what it prints while you are looking at
the lock screen; it is believed to be absent when unlocked.

1. Connect, unlock, then check: unlocked. Disconnect cleanly without sleeping the laptop, then check
   again. Locked now means the lock happens on disconnect.
2. If so, run `sudo defaults write /Library/Preferences/com.apple.RemoteManagement RestoreMachineState
   -bool NO`. Connect, unlock once, then disconnect and reconnect. One password means this is the fix.
3. If the session was unlocked before connect and locked after, the lock happens on connect. Try
   Standard and High Performance (Screen Sharing asks which). High Performance blanks the server's
   physical display when you log in as the console user, and that may be what locks it.
4. Rule out the client: connect from a non-Sequoia device. Delete the laptop's saved Screen Sharing
   password in Keychain Access and sign in as the console user by hand. Another identity can connect
   but cannot unlock the session.
5. Still unclear: run `sudo log stream --predicate 'process == "loginwindow" OR process CONTAINS
   "screensharing"'` over SSH while you connect. Then try `sudo sysadminctl -screenLock off
   -password -`, and Screen Sharing with Remote Management off.

Whatever works becomes a server-side recipe under the always-on goal, so any client macOS benefits.
Its verify reads the same setting back. Cost: anyone at the physical keyboard gets the desktop.
Auto-login already gives them that after every reboot, so this adds little, but the recipe says so.
The Screens app's curtain mode also skips the prompt, but it depends on the client, so it does not
meet the requirement.

Sources: [Apple, Golden Gate 27 security notes](https://support.apple.com/en-us/149035),
[Edovia, "log in twice"](https://support.edovia.com/en/screens-4/troubleshooting/log-in-twice-mac),
[RestoreMachineState gist](https://gist.github.com/jabenninghoff/a0341af66b3e156ab07fd2c5fdba614c).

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
