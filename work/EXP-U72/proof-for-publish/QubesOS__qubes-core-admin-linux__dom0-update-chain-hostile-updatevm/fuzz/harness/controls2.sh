set -e
cd /fuzz/build-src/fuzz/target/x86_64-unknown-linux-gnu/release
export EXP_U72_KEYDB=/fuzz/keydb EXP_U72_SEEDS=/fuzz/seeds EXP_U72_ACCEPT_DIR=/fuzz/accepted
rm -rf /fuzz/accepted; mkdir -p /fuzz/accepted
./canon_full -detect_leaks=0 -runs=0 /fuzz/corpus/canon_full 2>&1 | grep -E 'INITED|DONE|ERROR|panicked' || true
echo "accepted after canon_full corpus: $(ls /fuzz/accepted/*.out.rpm | wc -l)"
./canon_splice -detect_leaks=0 -runs=0 /fuzz/corpus/canon_splice 2>&1 | grep -E 'INITED|DONE|ERROR|panicked' || true
echo "accepted after canon_splice corpus: $(ls /fuzz/accepted/*.out.rpm | wc -l)"
cd /fuzz && python3 /fuzz/cfg/oracle.py 100
python3 - <<'PY'
import json
r = json.load(open("/fuzz/oracle-report.json"))
for a in r["accepted"]:
    print(a["nevra_output"], a["output_passes_rpmkeys"], a["binary_output_identical"], a["librpm_sha256header_equals_verified"], a["meta"]["header_payload_sig"])
PY
mkdir -p /fuzz/control-baseline && cp /fuzz/oracle-report.json /fuzz/control-baseline/oracle-report-seeds.json
