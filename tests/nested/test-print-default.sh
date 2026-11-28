# Nested test (#166): by default Print writes the full screenshot as soon as the overlay opens.
itsova_call OpenOverlay si frozen 0 >/dev/null || fail "OpenOverlay failed"
for _ in $(seq 20); do
    [[ -n "$(newest_file '*')" ]] && break
    sleep 0.5
done
[[ -n "$(newest_file '*')" ]] || fail "Print wrote no file while the overlay is open"
fake 1 # Escape
sleep 1
grep -q "session end" "$home/itsova.log" || fail "Escape did not close the overlay"
[[ -n "$(newest_file '*')" ]] || fail "closing the overlay removed the Print file"
echo "ok"
