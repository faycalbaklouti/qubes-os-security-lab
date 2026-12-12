v=$(head -c 2250 /dev/urandom | base64 -w0)
i=0; fails=0
while [ $i -lt 40000 ]; do
  args=""; j=0
  while [ $j -lt 200 ]; do args="$args /l3/e$i $v"; i=$((i+1)); j=$((j+1)); done
  qubesdb-write $args 2>/dev/null || fails=$((fails+1))
done
echo "qubesdb-write batches failed in the qube: $fails of 200; local entries: $(qubesdb-list /l3/ | wc -l)"
