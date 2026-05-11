#!/bin/bash
# Configure a Mac mini as a stable headless server.
#
# Idempotent: safe to re-run. Reversible via revert.sh.
# Requires: sudo for power/update/spotlight/systemsetup commands.
#
# Usage: ./apply.sh [--dry-run]
#
# Toggles below let you skip sections you don't want.

set -u

# ---- toggles ------------------------------------------------------------
ENABLE_POWER=1           # pmset: no sleep, auto-restart, wake-on-LAN
ENABLE_PANIC_RESTART=1   # restart automatically after kernel panic
ENABLE_UPDATES_OFF=1     # disable automatic macOS / App Store updates
ENABLE_SPOTLIGHT_OFF=1   # disable Spotlight indexing on all volumes
ENABLE_TM_OFF=0          # disable Time Machine (set 1 if NOT a TM target)
ENABLE_SCREENSAVER_OFF=1 # disable screen saver + wake password
ENABLE_APPNAP_OFF=1      # disable App Nap (background app throttling)
ENABLE_HANDOFF_OFF=1     # disable Handoff / Continuity advertising
ENABLE_SIRI_OFF=1        # disable Siri + Apple Intelligence
ENABLE_SSH_ON=1          # ensure Remote Login (SSH) is on
ENABLE_USER_LAUNCHD=1    # disable per-user background daemons
# -------------------------------------------------------------------------

DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

USER_UID="$(id -u)"

say()  { printf '\n=== %s ===\n' "$1"; }
ok()   { printf '  [ok] %s\n' "$1"; }
warn() { printf '  [warn] %s\n' "$1"; }
run() {
  if (( DRY_RUN )); then
    printf '  [dry] %s\n' "$*"
    return 0
  fi
  if "$@"; then return 0; else return $?; fi
}

if (( ENABLE_POWER )); then
  say "Power management (pmset)"
  run sudo pmset -a sleep 0          && ok "system sleep off"
  run sudo pmset -a disksleep 0      && ok "disk sleep off"
  run sudo pmset -a displaysleep 0   && ok "display sleep off"
  run sudo pmset -a powernap 0       && ok "Power Nap off"
  run sudo pmset -a halfdim 0        && ok "pre-sleep dimming off"
  run sudo pmset -a womp 1           && ok "wake-on-LAN on"
  run sudo pmset -a autorestart 1    && ok "auto-restart after power loss on"
  run sudo pmset -a tcpkeepalive 1   && ok "TCP keepalive on"
fi

if (( ENABLE_PANIC_RESTART )); then
  say "Auto-restart after kernel panic"
  run sudo systemsetup -setrestartfreeze on && ok "restartfreeze on"
fi

if (( ENABLE_UPDATES_OFF )); then
  say "Automatic updates off"
  run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool false   && ok "auto-check off"
  run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload     -bool false   && ok "auto-download off"
  run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate ConfigDataInstall     -bool false   && ok "config data install off"
  run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool false   && ok "critical update install off"
  run sudo defaults write /Library/Preferences/com.apple.commerce       AutoUpdate            -bool false   && ok "App Store auto-update off"
  run sudo softwareupdate --schedule off && ok "softwareupdate schedule off"
fi

if (( ENABLE_SPOTLIGHT_OFF )); then
  say "Spotlight indexing off"
  run sudo mdutil -a -i off && ok "indexing disabled on all volumes"
  run sudo mdutil -a -E     && ok "indexes purged"
fi

if (( ENABLE_TM_OFF )); then
  say "Time Machine off"
  run sudo tmutil disable && ok "Time Machine disabled"
fi

if (( ENABLE_SCREENSAVER_OFF )); then
  say "Screen saver off"
  run defaults -currentHost write com.apple.screensaver idleTime -int 0 && ok "screensaver idleTime 0"
  run defaults write com.apple.screensaver askForPassword -int 0        && ok "no password on wake"
fi

if (( ENABLE_APPNAP_OFF )); then
  say "App Nap off"
  run defaults write NSGlobalDomain NSAppSleepDisabled -bool YES && ok "App Nap globally disabled"
fi

if (( ENABLE_HANDOFF_OFF )); then
  say "Handoff / Continuity off"
  run defaults write com.apple.coreservices.useractivityd ActivityAdvertisingAllowed -bool false && ok "advertising off"
  run defaults write com.apple.coreservices.useractivityd ActivityReceivingAllowed   -bool false && ok "receiving off"
fi

if (( ENABLE_SIRI_OFF )); then
  say "Siri / Apple Intelligence off"
  run defaults write com.apple.assistant.support "Assistant Enabled"              -bool false && ok "Siri off"
  run defaults write com.apple.CloudSubscriptionFeatures.optIn device-enabled     -bool false && ok "Apple Intelligence opt-in off"
fi

if (( ENABLE_SSH_ON )); then
  say "Remote Login (SSH)"
  run sudo systemsetup -setremotelogin on && ok "SSH on"
fi

if (( ENABLE_USER_LAUNCHD )); then
  say "User-level launchd services off"
  SERVICES=(
    com.apple.homed
    com.apple.routined
    com.apple.parsecd
    com.apple.knowledge-agent
    com.apple.photoanalysisd
    com.apple.mediaanalysisd
    com.apple.assistantd
    com.apple.Siri.agent
    com.apple.suggestd
    com.apple.proactiveeventtrackerd
    com.apple.followupd
  )
  for svc in "${SERVICES[@]}"; do
    if run launchctl disable "user/${USER_UID}/${svc}" 2>/dev/null; then
      ok "disabled $svc"
    else
      warn "could not disable $svc (may not exist on this macOS)"
    fi
  done
fi

say "Done"
echo
echo "Manual follow-ups (cannot be scripted reliably):"
echo "  - Settings → Users & Groups → enable Automatic login for the server user"
echo "  - Settings → Apple ID → sign out (if iCloud not needed)"
echo "  - Wi-Fi off (if Ethernet only): networksetup -setairportpower en1 off"
echo "  - FileVault: if enabled, server will NOT boot unattended after power loss"
echo
echo "Reboot recommended for everything to take effect."
echo "Revert with: ./revert.sh"
