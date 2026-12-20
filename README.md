# agent-machine

An agentic runbook that interactively turns a Mac into an always-on server that runs
sandboxed coding agents — Claude Code and Codex, running in an isolated secure VM that
protects the Mac itself. Reachable from any device on your tailnet with options to run
headless and/or act as a VPN exit node. Logs actions and changes made to computer.

Use claude code to interactively drive a session, see Quick Start below.

WARNING: this project is suggested to be run with `claude --dangerously-skip-permissions`. It
also suggests that you turn off FileVault encryption if you want your server to auto restart.
You shouldn't proceed unless you understand the associated risks of these suggestions.


## Project status - Several useful working pieces!

August 2026 - Successfully used this project to successfully configure a Mac Mini M4:

- Reachable from anywhere on my tailnet over SSH and screen sharing.
- Running 24/7 with autologin on power failure or reboot, including a tailscale watchdog to
  make sure tailscale is restarted if it crashes.
- Acting as a tailscale exit node so I can selectively route traffic through my home internet
  connection when I'm at a cafe on untrusted wifi with my phone or laptop.
- Running headless with an HDMI dummy dongle installed to maintain resolution, and no mouse or
  keyboard attached.


## Quick Start

On your Mac with a monitor and keyboard (have a cheap HDMI dummy dongle on hand or on order
if you plan to run 24/7 headless):

```
git clone https://github.com/techpunch/agent-machine.git ~/agent-machine && cd ~/agent-machine
claude --enable-auto-mode  # could use --dangerously-skip-permissions but I found auto fine
```

Then in claude run `/setup`:

![Typing /setup in Claude Code, showing the command described as "Set this Mac up as an agent server, start to finish, with no docs to read"](docs/images/setup-command.png)

That's it! `/setup` asks what end state you want your machine in, and does as much of the
heavy lifting for you as it can to get you to your desired state, asking you for things
along the way only when it needs to.

You can stop reading now if you'd like and just do it.

### Optional first step: bring your claude config & shell setup

It can be nice to pave the home dir and ~/.claude dirs before running this project, if you
keep those in github or on backup.

Note to self: see my home dir private repo first https://github.com/bobfejes/homedir 

Then pave claude (WARNING: deletes existing ~/.claude dir):

```
rm -rf ~/.claude
git clone https://github.com/bobfejes/claude-clojure-plus.git ~/.claude
```

## What `/setup` does

It's a conversation that gets you to your end goal machine state as quickly as possible.

Before it starts, it tells you what it needs from you, and only what it needs given what you
picked — a Tailscale key, your admin password, a Docker account for the agent sandbox, a Claude
subscription, a GitHub token for the agents to push with, an HDMI dummy plug if you want the
machine headless. It installs everything else itself.

It proves the server survives a reboot untouched *before* it tells you it is safe to unplug the
keyboard and swap the monitor for the dongle.

Run it again any time. It re-checks everything, offers only what is still missing, and re-running a
finished step is a no-op.

## Setup options (multi-select)

| | |
|---|---|
| Reach it from anywhere | SSH and screen sharing over Tailscale, no ports opened |
| Keep running unattended | Never sleeps, comes back by itself after a power cut |
| Run with no monitor or keyboard | Proves reboot survival first, then you unplug |
| Route your traffic through it | Use it as a Tailscale exit node on untrusted wifi |
| Log in with keys, not passwords | SSH stops taking the admin password; Screen Sharing still does |
| Screen Sharing asks for one password | It stops locking the desktop on disconnect; the desktop stays unlocked between connections |
| Run coding agents on it | WIP - Claude Code and Codex in one sandbox, pushing branches to GitHub |
| Drive many projects at once | WIP - A persistent terminal grid inside the sandbox, from anywhere |
| Stop running what nobody uses | Spotlight, screen saver and desktop widgets off, so agents get the CPU |

## Using the agents (WIP)

From your laptop or phone, `ssh <your-mac> -t agents` drops you into the terminal grid inside the
sandbox. In a pane, clone a project and start an agent:

```
git clone https://github.com/<you>/<project> ~/<project> && cd ~/<project>
claude        # or codex
```

The agent works on a branch and opens a pull request; you review and merge on GitHub. Why it is
built this way is in [`docs/host-agent-design.md`](docs/host-agent-design.md).

## Ask it things later

This repo is also useful for asking claude questions about the machine you built with it. Six
months from now you will not remember how the tailnet is configured, which password-manager
entry holds the tailnet key, or what you turned off and why. Open claude in this directory on
the server and ask in plain words:

- what did we turn off on this machine, and why?
- can this machine access my laptop or is it only one way?
- has this thing actually survived a power cut, or did we only configure it to?
- how do I revoke access if the Mac gets stolen?
- how do I remote screen into this computer?

The answers come from this server — its recipes, its own record, and a log of every action ever
taken on it — so they are about this machine rather than a machine in general. `/cookbook` gives
the same picture as a report: what is true right now, item by item, and what is still missing.

## Keep a copy of the details off the server

The server carries its own record — config in `~/.agent-machine/server.env`, what is applied in
`server.md`, and a full history of every action in `run.log`. That is deliberate; there is no central
inventory to drift.

But all three are on the box you would be trying to rebuild. Keep a human copy somewhere else: the
machine's name and Tailscale IP, the admin user, whether FileVault is off, which password-manager
entry holds your tailnet key — pointers, never the secrets themselves — and how to revoke everything
if the Mac is stolen. `/setup` offers to print it for you at the end. Put it in your password manager
or a note on your laptop; not in this repo, and never inside an agent sandbox.

## More

In case you're curious to know more about how it works and the internals:

- [`docs/running-the-cookbook.md`](docs/running-the-cookbook.md) — driving it yourself without
  `/setup`, and reading the records it leaves behind.
- [`docs/secrets-and-egress.md`](docs/secrets-and-egress.md) — what may live in the sandbox, and why yolo
  mode on the Mac itself is only for this repo. Read before putting a project in there.
- [`docs/pushing-agent-code.md`](docs/pushing-agent-code.md) — how agents push branches, and what
  stops that reaching `main`.
- [`docs/host-agent-design.md`](docs/host-agent-design.md) — what this machine is for, and why it is
  built this way.
- [`docs/shared-setup.md`](docs/shared-setup.md) — accounts and tailnet, once before the first server.
- [`FAQ.md`](FAQ.md) — short answers, starting with why sbx rather than Colima.
- [`CLAUDE.md`](CLAUDE.md) — repo layout and how to write a recipe.

Agent isolation uses [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/), which is
proprietary and needs a free Docker account. The host layer does not depend on it.

Not built yet, each carrying a contract in its recipe directory explaining what it is waiting on:
encryption at rest that survives an unattended reboot (`recipes/make-data-encrypted/`), and stopping
macOS from installing an update and rebooting out from under running agents
(`recipes/make-updates-manual/`, which also tells you how to do it by hand meanwhile).

## License

[MIT](LICENSE). Provided as is, with no warranty of any kind — which is worth reading rather than
skipping past, given this configures your machine as root, runs agents with permissions skipped, and
turns off disk encryption. You are responsible for what you run it on.
