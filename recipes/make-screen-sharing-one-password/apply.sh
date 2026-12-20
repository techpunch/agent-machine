#!/bin/bash
. "$(dirname "$0")/../../lib/common.sh"
need_root

/usr/bin/defaults write /Library/Preferences/com.apple.RemoteManagement RestoreMachineState -bool NO
ok "RestoreMachineState=NO: Screen Sharing no longer locks the session on disconnect"
note "Takes effect at the next disconnect. If the session is locked now, unlock it once more on the next connect."
