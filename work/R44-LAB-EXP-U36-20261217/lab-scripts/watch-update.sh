while :; do
  out=$(timeout 90 /srv/e2e/u36v/bin/dom0-exec-locked.sh u36v "grep -E \"^== |UPDATE_DONE|rc=[1-9]\" /root/e2e/u36v-lab/update.log | tail -6" 60 2>/dev/null)
  echo "$out" | grep -q UPDATE_DONE && { echo "UPDATE_FINISHED"; echo "$out"; exit 0; }
  sleep 60
done
