#!/bin/bash
set -f
export LC_ALL=C
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
HOSTS=${WRITER_GUARD_HOSTS-aws2}
while true; do
  for host in $HOSTS; do
    case $host in aws2|lanes4) ;; *) echo 'WRITER-GUARD invalid host' >&2; continue ;; esac
    if ! out=$(timeout 120 ssh -n "${SSHO[@]}" "$host" 'python3 /srv/lanes/writer_gemini_guard.py' 2>/dev/null); then
      echo "WRITER-GUARD detection failed ($host)" >&2
      continue
    fi
    while read -r tag lane since; do
      [ "$tag" = ON-GEMINI ] || continue
      if [[ ! $lane =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ || ! $since =~ ^[A-Za-z0-9._:+-]+$ ]]; then
        echo "WRITER-GUARD invalid detection ($host)" >&2
        continue
      fi
      if timeout 120 ssh -n "${SSHO[@]}" "$host" "bash /srv/lanes/lane_stop.sh $lane" >/dev/null 2>&1; then
        echo "WRITER-GUARD stopped $lane ($host, disallowed model since $since)"
      else
        echo "WRITER-GUARD stop failed for $lane ($host, disallowed model since $since)" >&2
      fi
    done <<< "$out"
  done
  sleep 60
done
