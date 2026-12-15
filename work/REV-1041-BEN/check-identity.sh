set -u
L=/srv/lanes/REV-1041-BEN/tmp; LD=/srv/qubes-lab/runs/completion-20261212/REV-1041-BEN
for pair in "REV-1041-BEN-kind:issue-11418-body.md" "REV-1041-BEN-kind:QubesOS-qubes-issues-11418.title.txt" "REV-1041-BEN-kind:QubesOS-qubes-core-admin-1041.title.txt" "REV-1041-BEN-reply:comment.md" "REV-1041-BEN-reply:reply-inline.md"; do
  item=${pair%%:*}; f=${pair#*:}
  a=$(sha256sum /srv/lanes/council/$item/round-4/inputs/$f 2>/dev/null | cut -d' ' -f1)
  b=$(ssh aws "sha256sum $LD/planned/$f" | cut -d' ' -f1)
  c=$(sha256sum $L/planned/$f | cut -d' ' -f1)
  if [ -n "$a" ] && [ "$a" = "$b" ] && [ "$b" = "$c" ]; then echo "SAME $item round-4 $f $a"; else echo "DIFF $item $f council=$a aws=$b local=$c"; fi
done