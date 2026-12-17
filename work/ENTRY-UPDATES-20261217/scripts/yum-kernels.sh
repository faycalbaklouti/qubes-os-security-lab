
set -u
out=/srv/lanes/ENTRY-UPDATES-20261217/scratch/yum
mkdir -p $out
date -u +%FT%TZ
for rel in r4.3 r4.2; do for repo in current current-testing security-testing unstable; do
  url="https://yum.qubes-os.org/$rel/$repo/host/"
  dists=$(curl -fsS --max-time 60 "$url" | grep -oE 'href="fc[0-9]+/"' | grep -oE 'fc[0-9]+' | sort -u)
  for d in $dists; do
    u="https://yum.qubes-os.org/$rel/$repo/host/$d/rpm/"
    curl -fsS --max-time 120 "$u" -o $out/$rel-$repo-$d.html || { echo "FAIL $u"; continue; }
    echo "== $rel $repo $d: $(grep -oE 'href="kernel[^"]*\.rpm"' $out/$rel-$repo-$d.html | grep -vE 'devel|debug|src' | wc -l) kernel rpms"
    grep -oE 'href="kernel(-latest|-6[0-9]+|-[0-9]{2,3})?-[0-9][^"]*\.x86_64\.rpm"' $out/$rel-$repo-$d.html | sed 's/href="//;s/"//' | grep -vE 'devel|debug|qubes-vm' | sort -V | tail -12 | sed 's/^/   /'
    grep -oE 'href="kernel[^"]*\.rpm"[^<]*</a>[^<]*' $out/$rel-$repo-$d.html | grep -E 'kernel-(6[16]|612)-' | grep -v qubes-vm | tail -4 | sed 's/^/   ROW /'
  done
done; done
