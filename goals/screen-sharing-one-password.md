---
name: screen-sharing-one-password
summary: Screen Sharing asks for one password, not two
order: 6
recipes: [make-screen-sharing-one-password]
---

On macOS 27, Screen Sharing locks the server's session each time you disconnect. Each connect then
asks for the password twice: once to connect, then again on the lock screen. This stops the lock, so
you get the desktop after the first password.

The cost: between connections, the desktop is left unlocked. If a future bug lets someone skip the
Screen Sharing password and then use the screen, they get the desktop, not a lock screen. They
would need to reach Screen Sharing first, and this goal makes sure only devices on your tailnet
can.
