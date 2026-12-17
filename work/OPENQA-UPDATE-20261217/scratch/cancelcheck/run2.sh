
set -u
W=/srv/lanes/OPENQA-UPDATE-20261217/work
for ref in gh_main b1t b1t-0124; do
  echo "######## tree: $ref"
  podman run --rm --network=none -v $W:/work:Z -w /work/cancelcheck/wt-$ref -e PYTHONPATH=/work/cancelcheck/wt-$ref:/work/qubes-core-qrexec localhost/oqu-f41-coredom0-test timeout 60 python3 /work/cancelcheck/cancel_reply_check.py 2>&1 | grep -v '^tree:' | tail -8
done
