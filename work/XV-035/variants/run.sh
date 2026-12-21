#!/bin/bash
X=/srv/lanes/xenwave
cd /srv/lanes/XV-035/variants || exit 1
n=0
while IFS=$'\t' read -r lead kind a b; do
	n=$((n + 1))
	out=$(printf 'run-%02d-%s-%s.tsv' "$n" "$lead" "$kind")
	if [ "$kind" = similar ]; then
		printf '# %s similar %s\n' "$lead" "$a" > "$out"
		"$X/venv/bin/python" "$X/xenidx.py" similar "$a" -k 12 >> "$out" 2>&1
	else
		printf '# %s query --tree %s %s\n' "$lead" "$a" "$b" > "$out"
		"$X/venv/bin/python" "$X/xenidx.py" query --tree "$a" "$b" -k 12 >> "$out" 2>&1
	fi
	echo "done $n $lead $kind rc=$?"
done < runs.tsv
echo ALL-DONE
