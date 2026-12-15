T=/root/completion-20261212/EXP-U27/tools; D=/root/completion-20261212/EXP-U27/runs/t0-baseline2
sed -i 's/if len(p) < 7 or p\[1\] in/if len(p) < 6 or p[1] in/; s/mark = float(p\[0\]), p\[1\], " ".join(p\[6:\])/mark = float(p[0]), p[1], " ".join(p[5:])/' $T/analyze.py
grep -n 'len(p) < 6\|join(p\[5:\])' $T/analyze.py
head -4 $D/sniff.log; python3 $T/analyze.py $D | tee $D/summary.txt
