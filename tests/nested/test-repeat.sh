# Nested test (#168): the repeat shortcuts. Without a last capture they open the overlay in the
# matching mode; afterwards they repeat the same target, the recording shortcut stops on the second
# press, and a target that is gone gives an error instead of another target. The three shortcuts
# are bound by default.
log="$home/itsova.log"
seen() { grep -c -- "$1" "$log"; }
invoke() {
    busctl --user call org.kde.kglobalaccel /component/itsova org.kde.kglobalaccel.Component invokeShortcut s \
        "$1" >/dev/null || fail "could not invoke $1"
}
# Default bindings, read from KGlobalAccel (the rc file is written lazily). Qt key codes:
# Ctrl+Print 83886089, Ctrl+Shift+Print 117440521, Ctrl+Alt+Print 218103817.
info=$(busctl --user call org.kde.kglobalaccel /component/itsova org.kde.kglobalaccel.Component allShortcutInfos)
bound() { # bound <action> <keycode>: the key follows the action's six strings
    python3 - "$info" "$1" "$2" <<'PY'
import shlex, sys
info, action, code = sys.argv[1:]
tokens = shlex.split(info)
i = tokens.index(action)
sys.exit(0 if code in tokens[i + 6:i + 10] else 1)
PY
}
bound capture-repeat 83886089 || fail "capture-repeat not bound to Ctrl+Print: $info"
bound record-toggle 117440521 || fail "record-toggle not bound to Ctrl+Shift+Print"
if [[ "$info" == *'"record-pause"'* ]]; then
    bound record-pause 218103817 || fail "record-pause not bound to Ctrl+Alt+Print"
fi

# Recording: no last recording yet, so the shortcut opens the record overlay.
invoke record-toggle
sleep 2
[[ $(seen 'record overlay requested') -ge 1 ]] || fail "no last recording: the overlay did not open"
fake 1 1 # Escape closes the overlay without recording
sleep 1
[[ "$(recording_state)" == idle ]] || fail "Escape started a recording"
grep -q '^RecordingTarget=' "$home/.config/itsovarc" && fail "Escape stored a last recording"

# A real recording becomes the last one.
itsova_call StartRecording si "screen:Virtual-0" 0 >/dev/null
for _ in $(seq 20); do [[ "$(recording_state)" == recording ]] && break; sleep 0.25; done
sleep 1
itsova_call StopRecording >/dev/null
wait_recording_idle 20 || fail "first recording did not finish"
grep -q '^RecordingTarget=screen:Virtual-0' "$home/.config/itsovarc" || fail "last recording not stored"
invoke record-toggle
for _ in $(seq 20); do [[ "$(recording_state)" == recording ]] && break; sleep 0.25; done
[[ "$(recording_state)" == recording ]] || fail "the shortcut did not repeat the recording"
grep -q 'repeat recording "screen:Virtual-0"' "$log" || fail "not the last target"
sleep 1
invoke record-toggle
wait_recording_idle 20 || fail "the second press did not stop"

# A window that is gone: an error, no other target.
win=$(first_window_id)
itsova_call StartRecording si "window:$win" 0 >/dev/null
for _ in $(seq 20); do [[ "$(recording_state)" == recording ]] && break; sleep 0.25; done
sleep 1
itsova_call StopRecording >/dev/null
wait_recording_idle 20 || fail "window recording did not finish"
pkill -x kcalc || true
sleep 2
invoke record-toggle
sleep 2
[[ "$(recording_state)" == idle ]] || fail "a gone window was replaced by another target"
grep -q 'Could not repeat the recording' "$log" || fail "no error for the gone window"

# Screenshot: no last screenshot yet, so the shortcut opens the capture overlay.
before=$(ls "$home/Pictures/itsova" 2>/dev/null | wc -l)
invoke capture-repeat
sleep 2
[[ $(seen 'session start') -ge 2 ]] || fail "no last screenshot: the overlay did not open"
fake 1 # Escape keeps the Print screenshot, which is the last screenshot now
sleep 1
grep -q '^ScreenshotTarget=all' "$home/.config/itsovarc" || fail "the Print screenshot was not stored"
after=$(ls "$home/Pictures/itsova" | wc -l)
invoke capture-repeat
for _ in $(seq 20); do [[ $(ls "$home/Pictures/itsova" | wc -l) -gt $after ]] && break; sleep 0.25; done
[[ $(ls "$home/Pictures/itsova" | wc -l) -gt $after ]] || fail "the shortcut did not repeat the screenshot"
[[ $(seen 'repeat screenshot "all"') -ge 1 ]] || fail "not the last screenshot target"
# The same through D-Bus (#169).
after=$(ls "$home/Pictures/itsova" | wc -l)
itsova_call RepeatLastScreenshot >/dev/null || fail "RepeatLastScreenshot failed"
for _ in $(seq 20); do [[ $(ls "$home/Pictures/itsova" | wc -l) -gt $after ]] && break; sleep 0.25; done
[[ $(ls "$home/Pictures/itsova" | wc -l) -gt $after ]] || fail "RepeatLastScreenshot did not capture"
echo "ok (files before $before, after $(ls "$home/Pictures/itsova" | wc -l))"
