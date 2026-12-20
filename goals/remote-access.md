---
name: remote-access
summary: Reach it from anywhere
order: 1
recipes: [make-remote-accessible, join-tailnet, make-screen-sharing-tailnet-only]
---

SSH and screen sharing over Tailscale, so you can drive this Mac from your laptop or phone
without opening a single port to the internet. Screen Sharing answers only over Tailscale, not to
other devices on your local network; a pf rule enforces that. SSH stays reachable on the local
network too, as the way back in if Tailscale breaks.

This is the one to pick first. Everything else is easier once you can reach the machine
without standing in front of it.
