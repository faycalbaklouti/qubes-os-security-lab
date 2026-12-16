#!/bin/bash
# gui-fuzz: one gui-agent fuzz worker (inside its own container).
# usage: run-agent-worker.sh <id> <tag> <deadline-epoch> <slice-seconds> <variant> [variant...]
ID=$1; TAG=$2; DEADLINE=$3; SLICE=$4; shift 4
VARIANTS=("$@")
export DISPLAY=:1
mkdir -p /run/qubes /out/logs /out/crashes /out/corpus-$TAG
export ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1:max_malloc_fill_size=1048576:detect_stack_use_after_return=1:strict_string_checks=1:symbolize=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1
export U22_LEAK_LOG=/out/logs/leaks-$TAG-$ID.log
n=0
while [ $(date +%s) -lt $DEADLINE ]; do
  VAR=${VARIANTS[$((n % ${#VARIANTS[@]}))]}; n=$((n + 1))
  unset U22_AGENT_ARGS U22_AGENT_UINPUT U22_AGENT_WIPE
  MAXLEN=12000; SEEDS=/work/seeds-agent
  case "$TAG" in ar43*) SEEDS=/work/seeds-agent-r43 ;; esac
  case "$VAR" in
    default) ;;
    verbose) export U22_AGENT_ARGS="-v -v" ;;
    uinput)  export U22_AGENT_UINPUT=1 ;;
    wipe)    export U22_AGENT_WIPE=1 ;;
    nomod)   export U22_AGENT_ARGS="-M -c" ;;
    big)     MAXLEN=450000; SEEDS="/work/seeds-agent /work/seeds-agent-big" ;;
    *) echo "unknown variant $VAR"; exit 2 ;;
  esac
  rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
  Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset >> /out/logs/xvfb-$ID.log 2>&1 &
  XPID=$!
  for i in $(seq 1 200); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.05; done
  left=$((DEADLINE - $(date +%s))); [ $left -lt 5 ] && { kill $XPID; break; }
  t=$SLICE; [ $left -lt $t ] && t=$left
  echo "$(date -u +%FT%TZ) start id=$ID tag=$TAG variant=$VAR slice=$t" >> /out/logs/worker-$ID.events
  /work/build/$TAG/agent_fuzz /out/corpus-$TAG $SEEDS -max_len=$MAXLEN -timeout=10 -rss_limit_mb=6000 \
     -detect_leaks=0 -max_total_time=$t -close_fd_mask=3 -reload=1 -print_final_stats=1 \
     -artifact_prefix=/out/crashes/$TAG-$VAR-$ID- >> /out/logs/fuzz-$TAG-$ID.log 2>&1
  rc=$?
  echo "$(date -u +%FT%TZ) end id=$ID tag=$TAG variant=$VAR rc=$rc" >> /out/logs/worker-$ID.events
  kill $XPID 2>/dev/null; wait $XPID 2>/dev/null
done
echo "$(date -u +%FT%TZ) worker $ID done" >> /out/logs/worker-$ID.events
