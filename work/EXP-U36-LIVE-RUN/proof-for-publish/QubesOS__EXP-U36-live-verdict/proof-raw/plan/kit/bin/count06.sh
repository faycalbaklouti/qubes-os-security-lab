f=$1
s1=$2
s2=$3
echo "lines: $(wc -l < "$f")"
echo "starting with '$s1 <': $(grep -c "^$s1 <" "$f")"
echo "starting with '$s2 <': $(grep -c "^$s2 <" "$f")"
echo "starting with neither: $(grep -v -c -E "^($s1|$s2) <" "$f")"
echo "S2 records anywhere: $(grep -o 'S2-SEQ-[0-9]*-END' "$f" | wc -l)"
echo "S2 records inside a $s1 line: $(grep "^$s1 <" "$f" | grep -c "$s2 <6> S2-SEQ")"
echo "examples:"
grep "^$s1 <" "$f" | grep -o -E ".{30}$s2 <6> S2-SEQ-[0-9]+-END" | head -3
