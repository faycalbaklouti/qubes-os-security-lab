#!/bin/bash
# Coverage of each final campaign corpus (plus seeds) on the -fcoverage-mapping builds.
set -u
C=/srv/audit/qrexec-fuzz/work/camp
B=/srv/audit/qrexec-fuzz/work/build-cov
O=/srv/audit/qrexec-fuzz/work/cov
QM=/srv/audit/qrexec-fuzz/work/wt/qubes-core-qrexec-main
QS=/srv/audit/qrexec-fuzz/work/wt/qubes-core-qrexec-v4.3.15
DM=/srv/audit/qrexec-fuzz/work/wt/qubes-core-qubesdb-main
DS=/srv/audit/qrexec-fuzz/work/wt/qubes-core-qubesdb-v4.3.3
mkdir -p "$O"
run() {
  local name=$1 bin=$2 seeds=$3; shift 3
  local d=$O/$name
  mkdir -p "$d"
  echo "# $name host=$(hostname) date=$(date -u +%FT%TZ) inputs=$(ls "$C/corpus/$name" | wc -l)+$(ls "$seeds" | wc -l)" > "$d/run.log"
  ASAN_OPTIONS=detect_leaks=0 LLVM_PROFILE_FILE="$d/%p.profraw" taskset -c 8-15 "$bin" -runs=0 -detect_leaks=0 \
    "$C/corpus/$name" "$seeds" >> "$d/run.log" 2>&1
  llvm-profdata merge -sparse "$d"/*.profraw -o "$d/merged.profdata" && rm -f "$d"/*.profraw
  llvm-cov report "$bin" -instr-profile="$d/merged.profdata" "$@" > "$d/report-files.txt" 2>&1
  llvm-cov report -show-functions "$bin" -instr-profile="$d/merged.profdata" "$@" > "$d/report-functions.txt" 2>&1
  llvm-cov export -summary-only "$bin" -instr-profile="$d/merged.profdata" "$@" > "$d/summary.json" 2>/dev/null
  echo "== $name"; tail -1 "$d/report-files.txt"
}
S=/srv/audit/qrexec-fuzz/work/seeds-clean
run h1-main $B/qrexec-main/h1_daemon_agentmsg $S/h1 $QM/daemon/qrexec-daemon.c $QM/daemon/qrexec-daemon-common.c $QM/libqrexec/exec.c $QM/libqrexec/ioall.c
run h1-v4.3.15 $B/qrexec-v4.3.15/h1_daemon_agentmsg $S/h1 $QS/daemon/qrexec-daemon.c $QS/daemon/qrexec-daemon-common.c $QS/libqrexec/exec.c $QS/libqrexec/ioall.c
run h2-main $B/qrexec-main/h2_process_io $S/h2 $QM/libqrexec/process_io.c $QM/libqrexec/remote.c $QM/libqrexec/write-stdin.c $QM/libqrexec/buffer.c $QM/libqrexec/txrx-vchan.c $QM/agent/qrexec-agent-data.c $QM/daemon/qrexec-daemon-common.c
run h2-v4.3.15 $B/qrexec-v4.3.15/h2_process_io $S/h2 $QS/libqrexec/process_io.c $QS/libqrexec/remote.c $QS/libqrexec/write-stdin.c $QS/libqrexec/buffer.c $QS/libqrexec/txrx-vchan.c $QS/agent/qrexec-agent-data.c $QS/daemon/qrexec-daemon-common.c
run h3-agent-main $B/qrexec-main/h3_agent_ctrl $S/h3 $QM/agent/qrexec-agent.c $QM/libqrexec/exec.c
run h4-main $B/qrexec-main/h4_toml $S/h4 $QM/libqrexec/toml.c
run h5-qdb-main $B/qdb-main/h5_qdb_seq $S/h5 $DM/daemon/db-cmds.c $DM/daemon/db-core.c $DM/daemon/buffer.c
run h5-qdb-v4.3.3 $B/qdb-v4.3.3/h5_qdb_seq $S/h5 $DS/daemon/db-cmds.c $DS/daemon/db-core.c $DS/daemon/buffer.c
run h6-vchan $B/vchan/h6_vchan_ring $S/h6 $B/vchan/io_hooked.c /srv/audit/qrexec-fuzz/work/vchan-src/xen/tools/libs/vchan/init.c /srv/audit/qrexec-fuzz/work/src/qubes-core-vchan-xen/vchan/io.c
