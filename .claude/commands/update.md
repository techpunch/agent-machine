---
description: Check what has gone stale on this server and in the cookbook, then fix it
---

Two jobs that look like one and are not. Keep them apart, in this order.

Start with `./bin/cookbook stale`. It takes half a minute and reaches the network. It reports
facts only — what is outdated, what is upgradable, how old the image is — and then lists the
questions it cannot answer from the machine.

## Part one: this server

Everything under `== this server` is patching. Report it plainly, ordered by what actually
carries risk rather than by what has the biggest number.

Then offer to apply, and be specific about consequence, because these are not equal:

- `brew upgrade` — usually safe, occasionally breaks a formula something else depends on.
  Say how many packages. On a server running agents, take it.
- Extra sandboxes. Agents run in one, `SBX_SANDBOX` (default `agents`); any other in `sbx ls` is
  left over and costs disk — `sbx rm <name>`, which asks for confirmation. Never remove the
  shared one without saying what it holds: removing it deletes every checkout inside, and
  anything not yet pushed is gone.
- macOS updates — these reboot the machine. Fine on a server that has proved it comes back
  unattended, and `make-headless` is exactly that proof. Confirm before triggering, tell the
  user it will drop the connection, and say roughly how long before it is reachable again.

Do not batch these into one silent sweep. Apply, confirm each worked, and say what changed.

## Part two: the cookbook

Everything under `== needs judgment` is a question about the world, so research it. This part
produces a commit, not a patched machine, and the fix reaches every server that pulls the repo.

- The `sbx` network policy preset. `allow-all` is the default, chosen so agents can read any
  documentation. Is that still right for what actually runs in the sandbox, and does
  `have-agent-sandbox`'s verify still show a sandbox cannot reach the Mac's SSH? `allow-all`
  keeps the Mac out only because of the deny rules apply adds.
- The GitHub token agents push with. Still limited to the repos agents work on, still a ruleset
  on `main` in each, and how long until it expires?
- `sbx` itself. It is proprietary and free at time of writing — check that both are still
  true, and look for releases that fix something worth having. A newer version for its own
  sake is not a reason; a fix is.
- Tailscale, Claude Code and Codex. Same question, plus any advisories. Both agents have a
  remote-control feature whose state in a sandbox has moved twice already — `have-coordination`
  records where each stands, and that is exactly the kind of claim that goes stale silently.
- The blocked recipes. Read each `blocked_by` and ask whether it is still true. This is the
  one that rots quietest: a recipe deferred because "nothing needs it today" stays deferred
  long after something does. If a reason has expired, say so and propose unblocking.

Anything you change here, run `./bin/check`, and update whatever doc asserted the old fact —
that is the standing rule in `CLAUDE.md`, and version claims are exactly the kind that go
stale in three places at once.

## Both halves

Say what you could not verify. A timed-out check is not a clean one, and `stale` prints when
it gave up rather than pretending.

Two things here are destructive: a macOS update reboots the machine, and `sbx rm` deletes every
checkout in that sandbox. Both are announced and confirmed first. But this runs against a machine
somebody depends on, so the rule is the same as everywhere else in this repo: diagnose, act
deliberately, and report what actually happened rather than what you intended.
