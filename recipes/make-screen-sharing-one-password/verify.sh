#!/bin/bash
. "$(dirname "$0")/../../lib/common.sh"

# ScreensharingAgent reads this when a viewer disconnects (ScreenState_Restore). Absent means the
# default, which is on: it puts back the lock state from connect time, and so re-locks the session.
val=$(/usr/bin/defaults read /Library/Preferences/com.apple.RemoteManagement RestoreMachineState 2>/dev/null || true)
case "$val" in
  0)  ok "Screen Sharing leaves the session as it is on disconnect (RestoreMachineState=0)" ;;
  1)  miss "Screen Sharing re-locks the session on disconnect (RestoreMachineState=1)" ;;
  "") miss "Screen Sharing re-locks the session on disconnect (RestoreMachineState not set; default is on)" ;;
  *)  miss "RestoreMachineState has an unexpected value: $val" ;;
esac

verify_result
