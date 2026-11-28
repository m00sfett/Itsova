# Nested test (#153): each quality tier records into a hidden file in the target folder, the
# reported path is the final name, and only the final file is left afterwards. The video folder
# setting sends the file to its own folder.
videos="$home/Videos/itsova"
for tier in low standard high; do
    msg=$(itsova_call StartRecordingWithQuality sis "screen:Virtual-0" 0 "$tier")
    [[ "$msg" == 's ""' ]] || fail "StartRecordingWithQuality $tier: $msg"
    for _ in $(seq 20); do [[ "$(recording_state)" == recording ]] && break; sleep 0.25; done
    sleep 1
    hidden=$(ls -A "$videos" | grep -c '^\.itsova-rec-[0-9]\{8\}_[0-9]\{6\}-.*\.mp4$' || true)
    [[ "$hidden" == 1 ]] || fail "$tier: expected one hidden recording file, found $hidden: $(ls -A "$videos")"
    state=$(itsova_call RecordingState)
    [[ "$state" == *"$videos/"*Virtual-0.mp4* && "$state" != *".itsova-rec-"* ]] \
        || fail "$tier: state does not report the final name: $state"
    [[ -s "$home/.local/state/itsova/pending-recordings.json" ]] || fail "$tier: no crash registry entry"
    sleep 1
    itsova_call StopRecording >/dev/null
    wait_recording_idle 20 || fail "$tier: recording did not finish"
    left=$(ls -A "$videos" | grep -c '^\.itsova-rec-' || true)
    [[ "$left" == 0 ]] || fail "$tier: hidden file left behind: $(ls -A "$videos")"
    [[ ! -e "$home/.local/state/itsova/pending-recordings.json" ]] || fail "$tier: registry entry left behind"
    newest="$videos/$(ls -t "$videos" | head -1)"
    [[ "$(stat -c %a "$newest")" == 644 ]] || fail "$tier: recording mode is $(stat -c %a "$newest"), not 644 (#176)"
    echo "$tier: $(ls -l "$videos" | tail -n +2 | wc -l) file(s), newest $(basename "$newest")"
    sleep 1 # distinct timestamps
done
[[ $(ls "$videos" | grep -c 'Virtual-0.*\.mp4$') == 3 ]] || fail "expected three recordings: $(ls "$videos")"
[[ -z "$(newest_file '*.mp4')" ]] || fail "a recording went to the screenshot folder"
msg=$(itsova_call StartRecordingWithQuality sis "screen:Virtual-0" 0 "ultra")
[[ "$msg" == *"Unknown recording quality"* ]] || fail "an unknown tier was accepted: $msg"
echo "ok"
