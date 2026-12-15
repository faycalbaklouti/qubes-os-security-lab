#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
date -u +"now=%FT%TZ"
cd /srv/qubes-lab/repos
n=0; moved=0
for d in */; do
  d=${d%/}
  [ -d "$d/.git" ] || continue
  def=$(git -C "$d" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
  [ -n "$def" ] || continue
  echo "$d $def $(git -C "$d" rev-parse "origin/$def")"
done > /tmp/udr-local.txt
wc -l < /tmp/udr-local.txt | sed 's/^/clones with a default branch: /'
cat /tmp/udr-local.txt | xargs -P 12 -L 1 sh -c 'r=$(git -C "$0" ls-remote origin "refs/heads/$1" 2>/dev/null | cut -f1); if [ -z "$r" ]; then echo "LSFAIL $0"; elif [ "$r" != "$2" ]; then echo "MOVED $0 $1 $2 -> $r"; fi' > /tmp/udr-moved.txt
echo "moved since the 04:45Z fetch: $(grep -c '^MOVED' /tmp/udr-moved.txt)  ls-remote failures: $(grep -c '^LSFAIL' /tmp/udr-moved.txt)"
cat /tmp/udr-moved.txt | cut -c1-200
cp /tmp/udr-moved.txt $LANE/raw/freshness-recheck.txt; date -u +"checked=%FT%TZ" >> $LANE/raw/freshness-recheck.txt
rm -f /tmp/udr-local.txt /tmp/udr-moved.txt
# scrub the aws host name (it embeds a private address) from this lane's raw files
grep -rl "ip-172-31" $LANE/raw $LANE/vchan-49 2>/dev/null | while read f; do sed -i 's/ip-172-31-[0-9]*-[0-9]*/aws/g' "$f"; echo "scrubbed $f"; done
grep -rIl -E "[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}" $LANE --include='*.txt' --include='*.log' --include='*.md' --include='*.json' 2>/dev/null | head -5 | sed 's/^/file with dotted quad (check): /'
echo "=== queued patches: names changed by the delta"
grep -n "_default_with_template\|_domain_stopped_future\|request_mem\|on_libvirt_domain_stopped\|_domain_stopped_coro" /srv/qubes-lab/runs/completion-20261212/EXP-U27/finding-01/patch/0001-api-internal-expire-temporary-firewall-rules-after-r.patch /srv/qubes-lab/runs/completion-20261212/IF7-fix/artifacts/qubes-core-admin-9855.patch | head -5; echo "(end)"
