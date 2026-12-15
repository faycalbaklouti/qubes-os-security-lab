#!/bin/bash
# Build the harness against four variants of tools/xenstored from xen.git
# staging fd1959f8f6f5 and run every mode. Logs go to harness/logs/.
set -e
L=/srv/qubes-lab/runs/completion-20261212/H1-xenstored
H=$L/harness
V=$L/variants
cp $L/build/test.c $H/test.c
cp $L/build/core_wrap.c $H/core_wrap.c
rm -rf "$V"; mkdir -p "$V"
mkvar() {   # name, commits to apply on top of staging
	local n=$1; shift
	mkdir -p $V/$n/tools $V/$n/xen/include
	cp -r $L/xen/tools/xenstored $V/$n/tools/xenstored
	rm -f $V/$n/tools/xenstored/*.o $V/$n/tools/xenstored/.*.d $V/$n/tools/xenstored/xenstored
	ln -s $L/xen/tools/include $V/$n/tools/include
	ln -s $L/xen/xen/include/public $V/$n/xen/include/public
	for c in "$@"; do
		git -C $L/xen-post format-patch -1 --stdout $c | patch -s -d $V/$n -p1
	done
	( cd $V/$n && git init -q && git add -A tools/xenstored && \
	  git -c user.name=h1 -c user.email=h1@local commit -qm "$n" )
}
A=$(git -C $L/xen-post rev-parse HEAD~1)
B=$(git -C $L/xen-post rev-parse HEAD)
mkvar pre
mkvar A $A
mkvar B $B
mkvar AB $A $B
for n in pre A B AB; do
	bash $H/build.sh $V/$n $H/xs_$n 2>&1 | tail -1
done
export ASAN_OPTIONS=detect_leaks=0:abort_on_error=0
export UBSAN_OPTIONS=print_stacktrace=0
for n in pre A B AB; do
	for m in 1 2 3 4 5 6 7 8 9; do
		set +e
		$H/xs_$n $m > $H/logs/$n-mode$m.log 2>&1
		rc=$?
		set -e
		asan=$(grep -m1 -o "AddressSanitizer: [a-z-]*" $H/logs/$n-mode$m.log || true)
		res=$(grep -m1 -o "RESULT: [A-Z]*" $H/logs/$n-mode$m.log || true)
		echo "$n mode$m rc=$rc ${asan:-no-asan-error} ${res:-no-result-line}"
	done
done | tee $H/logs/matrix.txt
# leak check for mode 6 (dom0 retarget / cycle) on pristine code
set +e
ASAN_OPTIONS=detect_leaks=1 $H/xs_pre 6 > $H/logs/pre-mode6-lsan.log 2>&1
echo "pre mode6 with LSan rc=$? $(grep -m1 'SUMMARY' $H/logs/pre-mode6-lsan.log)" | tee -a $H/logs/matrix.txt
ASAN_OPTIONS=detect_leaks=1 $H/xs_pre 5 > $H/logs/pre-mode5-lsan.log 2>&1
echo "pre mode5 with LSan rc=$? $(grep -m1 'SUMMARY' $H/logs/pre-mode5-lsan.log)" | tee -a $H/logs/matrix.txt
grep -h "runtime error" $H/logs/pre-mode*.log | sed 's/^.*tools\/xenstored\///' | sort | uniq -c | tee $H/logs/ubsan-pre.txt
