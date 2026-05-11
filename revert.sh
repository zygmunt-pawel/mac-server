#!/bin/bash
# Reverts apply.sh — restores macOS defaults where possible.
#
# Note: some settings have no clean "factory default" — we restore the most
# common pre-server values (e.g. sleep 10 min). Adjust if you used custom
# values before running apply.sh.

set -u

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

say "Power management (pmset → typical defaults)"
run sudo pmset -a sleep 10          && ok "system sleep → 10 min"
run sudo pmset -a disksleep 10      && ok "disk sleep → 10 min"
run sudo pmset -a displaysleep 10   && ok "display sleep → 10 min"
run sudo pmset -a powernap 1        && ok "Power Nap on"
run sudo pmset -a halfdim 1         && ok "pre-sleep dimming on"
run sudo pmset -a womp 0            && ok "wake-on-LAN off"
run sudo pmset -a autorestart 0     && ok "auto-restart off"

say "Auto-restart after kernel panic"
run sudo systemsetup -setrestartfreeze off && ok "restartfreeze off"

say "Automatic updates back on"
run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool true   && ok "auto-check on"
run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload     -bool true   && ok "auto-download on"
run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate ConfigDataInstall     -bool true   && ok "config data install on"
run sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool true   && ok "critical update install on"
run sudo defaults write /Library/Preferences/com.apple.commerce       AutoUpdate            -bool true   && ok "App Store auto-update on"
run sudo softwareupdate --schedule on && ok "softwareupdate schedule on"

say "Spotlight indexing back on"
run sudo mdutil -a -i on && ok "indexing re-enabled"

say "Time Machine back on (only effective if disabled previously)"
run sudo tmutil enable && ok "Time Machine enabled"

say "Screen saver defaults"
run defaults -currentHost delete com.apple.screensaver idleTime 2>/dev/null && ok "screensaver idleTime reset" || warn "no override to remove"
run defaults delete com.apple.screensaver askForPassword 2>/dev/null && ok "wake password reset" || warn "no override to remove"

say "App Nap back on"
run defaults delete NSGlobalDomain NSAppSleepDisabled 2>/dev/null && ok "App Nap re-enabled" || warn "no override to remove"

say "Handoff / Continuity back on"
run defaults delete com.apple.coreservices.useractivityd ActivityAdvertisingAllowed 2>/dev/null && ok "advertising reset" || warn "no override to remove"
run defaults delete com.apple.coreservices.useractivityd ActivityReceivingAllowed   2>/dev/null && ok "receiving reset"   || warn "no override to remove"

say "Siri / Apple Intelligence reset"
run defaults delete com.apple.assistant.support "Assistant Enabled" 2>/dev/null && ok "Siri reset" || warn "no override to remove"
run defaults delete com.apple.CloudSubscriptionFeatures.optIn device-enabled 2>/dev/null && ok "Apple Intelligence reset" || warn "no override to remove"

say "User-level launchd services back on"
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
  if run launchctl enable "user/${USER_UID}/${svc}" 2>/dev/null; then
    ok "enabled $svc"
  else
    warn "could not enable $svc"
  fi
done

say "Done"
echo "SSH stays on — we don't turn it off in revert (would lock you out)."
echo "Reboot recommended for changes to fully take effect."
