set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
ss -ltn | grep -E ':(42022|42023) ' && echo "PORTS BUSY" || echo "ports free"
if ! pgrep -f "rendezvous.py 42022 42023" > /dev/null; then
  setsid nohup python3 $W/scripts/rendezvous.py 42022 42023 $W/logs/rendezvous.log > $W/logs/rendezvous.out 2>&1 < /dev/null &
  sleep 1
fi
pgrep -af "rendezvous.py" | cut -c1-120; ss -ltn | grep -E ':(42022|42023) '; tail -n 2 $W/logs/rendezvous.log
