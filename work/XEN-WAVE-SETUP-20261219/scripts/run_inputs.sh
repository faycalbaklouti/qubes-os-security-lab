cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
for t in r43 r44; do ( /usr/bin/time -f "$t %es %MKB" work/venv/bin/python scripts/build_inputs.py work/build-$t trees/$t meta/$t/build > logs/build-inputs-$t.log 2>&1; echo "INPUTS_DONE $t rc=$?"; tail -n 3 logs/build-inputs-$t.log ) & done; wait; echo ALL_INPUTS_DONE
