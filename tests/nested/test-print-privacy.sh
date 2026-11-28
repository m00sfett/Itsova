# Nested test (#166): Privacy Mode keeps the Print capture in memory; Escape discards it unwritten.
itsova_call OpenOverlay si frozen 0 >/dev/null || fail "OpenOverlay failed"
sleep 3
grep -q "session start" "$home/itsova.log" || fail "no session start in the journal trail"
[[ -z "$(newest_file '*')" ]] || fail "Privacy Mode wrote $(newest_file '*')"
fake 1 # Escape
sleep 1
grep -q "session end" "$home/itsova.log" || fail "Escape did not close the overlay"
[[ -z "$(newest_file '*')" ]] || fail "a file appeared after closing: $(newest_file '*')"
echo "ok"
