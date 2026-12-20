---
name: make-screen-sharing-one-password
summary: Stop Screen Sharing from locking the session when you disconnect, so a connect asks for one password, not two.
requires: [make-remote-accessible, make-screen-sharing-tailnet-only]
root: yes
verify_root: no
gates: none
---

Without this, Screen Sharing asks for the password twice: once to connect, then again on the
server's lock screen. This recipe makes it ask once.

## What causes the second password

Screen Sharing locks the session when you disconnect. On the next connect, the session is
already locked, so you unlock it by hand. That is the second password.

The Unified Log shows it. On every disconnect, the same three lines appear:

```
ScreensharingAgent  ScreenState_Restore
loginwindow         SACLockScreenImmediate: sent by pid …, name: ScreensharingAgent
loginwindow         lockScreenImmediate … starting a direct lock
```

`ScreenState_Restore` puts the screen back to how it was when you connected. If the session was
locked then, it locks it again. After one lock, the loop never ends: connect to a locked session,
unlock it, disconnect, locked again. A laptop that sleeps during a session hits the same loop,
because sleep drops the connection and the client then reconnects.

The second password started when the first server moved to macOS 27 (Golden Gate). Apple does not
document a change, and why 27 started the loop is not known. The setting that controls it,
`RestoreMachineState`, is older. On macOS 27 the `ScreensharingAgent` binary still reads it, in the
`com.apple.RemoteManagement` domain.

Idle does not cause the lock on these servers. `make-always-on` sets `displaysleep 0`, `make-lean`
turns the screen saver off, and the HDMI dongle gives a real display, so the 300-second screen-lock
delay never starts.

## What it sets

```
sudo defaults write /Library/Preferences/com.apple.RemoteManagement RestoreMachineState -bool NO
```

With this set, disconnect leaves the session as it is. `ScreensharingAgent` reads the setting at
each disconnect, so the change applies from the next disconnect, even in a session that was open
when you applied it. Nothing needs a restart. If the session is locked when you apply this, you
unlock it one last time on the next connect. After that, each connect asks once.

Confirmed on an M4 Mac mini running 27.2.1. An agent that started before the change ran
`ScreenState_Restore` at the next disconnect and sent no lock. The reconnect landed on the
desktop after one password. The setting was still in place after the update to 27.3.

Source for the key: [RemoteManagement "hidden" options](https://gist.github.com/jabenninghoff/a0341af66b3e156ab07fd2c5fdba614c).

## What it costs

Between connections, the desktop stays unlocked. Two kinds of access get more from that:

- Physical access. Anyone who plugs a keyboard and monitor into the server gets the desktop.
  `make-auto-login` already gives them that after every reboot, so this adds little.
- A Screen Sharing login bypass that uses the screen. If a future bug lets someone skip the
  password and then use the screen, a locked session shows them the lock screen. With this recipe,
  they get the desktop. They need to reach port 5900 first, and this recipe requires
  [`make-screen-sharing-tailnet-only`](../make-screen-sharing-tailnet-only/recipe.md), so only a
  device on your tailnet can. Without it, any device on the server's local network could too.

The lock screen would not have stopped the bypass that was used in 2026. CVE-2026-65400 (fixed
6 August 2026) let an attacker skip the password. The attacker then read and wrote files as root
through Screen Sharing's file-copy helper, and did not use the screen at all. None of the write-ups
says that a locked session blocked it. Sources: [Huntress](https://www.huntress.com/blog/macos-screen-sharing-rce-patched),
[Hard2bit](https://hard2bit.com/en/blog/macos-screen-sharing-cve-2026-65400-root-without-credentials/).

Not tested: what another local account sees when it connects. `make-remote-accessible` lets every
local account use Screen Sharing. With the session locked, another account would meet the lock
screen; unlocked, it may reach this desktop. A server set up by this cookbook has one account, the
admin user, so check `dscl . list /Users UniqueID` before applying this on a Mac with more.

Nothing changes for SSH, for the agents in the sandbox, or for a program that already runs on the
Mac: none of them goes through the lock screen.

The first password, the one Screen Sharing asks for to connect, does not change. To undo it, run
the same command with `-bool YES`, or delete the key.

## Proving it

Verify reads the key back. That proves the setting, not the behaviour. Test the behaviour once:

1. Connect with `open vnc://<slug>` and log in. Unlock the session if it is locked.
2. Disconnect: close the Screen Sharing window on your laptop. Do not sleep the laptop to do it.
3. Connect again. You get the desktop after one password.

To see the lock state over SSH, run `ioreg -n Root -d1 | grep CGSSessionScreenIsLocked`. It prints
nothing while the session is unlocked. To check that a disconnect did not lock the session, run:

```
/usr/bin/log show --last 10m --predicate 'process == "loginwindow"' | grep SACLockScreenImmediate
```

After a disconnect, that prints nothing. Without this recipe, it prints a line sent by
`ScreensharingAgent`. Use `/usr/bin/log`: in zsh, a bare `log` is a shell builtin.
