---
name: client-ssh-key
summary: An SSH key on each laptop or phone you connect from, added to the server
when: during
---
Once SSH stops taking passwords, only a device whose key is on the server can log in. Do this from
each one while passwords still work.

Mac or Linux:

```
ssh-keygen -t ed25519            # only if ~/.ssh/id_ed25519 does not exist yet
ssh-copy-id <admin>@<server>     # asks for the password one last time
ssh <server>                     # should log you in with no password
```

Give the key a passphrase when `ssh-keygen` asks. Once passwords are off, the key file is the login,
and without a passphrase anyone who copies it off the laptop gets in. On a Mac, Apple's `ssh` keeps
the passphrase in your Keychain, so you type it once:

```
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
```

and, at the top of `~/.ssh/config`, so the key is loaded again after a restart:

```
Host *
    UseKeychain yes
    AddKeysToAgent yes
```

These work only with Apple's `/usr/bin/ssh`, not one from Homebrew.

Put a key on a second device as well. If a passphrase is forgotten and the Keychain lost, that key is
gone for good, and nobody can recover it. The fix is a new key, added from a device that still gets
in, or from a Terminal inside Screen Sharing.

Phone (Termius, Blink): create a key in the app and copy its public key. Then, from a computer that
already gets in, add it as one line:

```
ssh <server> 'cat >> ~/.ssh/authorized_keys'    # paste the key, Enter, then Ctrl-D
```

Screen Sharing does not change. On a Mac, `open vnc://<server>` (or Finder, Go, Connect to Server),
then log in as `<admin>` with its password. On a phone, a VNC app that supports macOS logins, such
as Screens. It is also the way back in if every key is lost, so keep that password strong, and keep
it somewhere other than your memory, such as a password manager.

Screen Sharing answers only over Tailscale, and SSH on the local network takes keys only. So if every
key is lost while Tailscale is down too, the only way in is a keyboard and monitor at the server.
