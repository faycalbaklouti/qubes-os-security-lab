#!/bin/bash
# For each mailed RFC: git am --3way on a clean staging worktree, alone,
# then build the touched tool with the project's normal flags.
# usage: am-check.sh <name>=<patchfile> ...
L=/srv/qubes-lab/runs/completion-20261212/H1-xenstored
W=$L/xen-am
BASE=fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4
if [ ! -d $W ]; then
	git -C $L/xen-post worktree add --detach $W $BASE >/dev/null 2>&1
	( cd $W && ./configure --disable-docs --disable-stubdom --disable-ocamltools \
	  --disable-qemu-traditional --disable-rombios --disable-seabios --disable-ipxe \
	  --disable-golang --disable-pvshim --with-system-qemu=/usr/bin/false --prefix=/usr \
	  >/dev/null 2>&1 && make -j6 -C tools/include >/dev/null 2>&1 && \
	  make -j6 -C tools/libs >/dev/null 2>&1 ) || { echo "setup failed"; exit 1; }
fi
cd $W
for arg in "$@"; do
	n=${arg%%=*}; f=${arg#*=}
	git am --abort >/dev/null 2>&1
	git checkout -q --detach $BASE
	git reset -q --hard $BASE
	if git -c user.name=h1 -c user.email=h1@local am -q --3way "$f" >/tmp/am.$$ 2>&1; then
		am=clean
		files=$(git diff --name-only $BASE HEAD | tr '\n' ' ')
	else
		am="FAIL: $(head -3 /tmp/am.$$ | tr '\n' ' ')"
		files=-
		git am --abort >/dev/null 2>&1
	fi
	b=skipped
	if [ "$am" = clean ]; then
		dirs=$(git diff --name-only $BASE HEAD | grep -oE '^tools/(xenstored|console)' | sort -u)
		b=ok
		for d in $dirs; do
			make -C $d clean >/dev/null 2>&1
			if ! make -j6 -C $d >/tmp/mk.$$ 2>&1; then
				b="FAIL($d): $(grep -m2 -E 'error' /tmp/mk.$$ | tr '\n' ' ')"
			fi
		done
	fi
	echo "$n | am: $am | files: $files | build: $b"
done
rm -f /tmp/am.$$ /tmp/mk.$$
git checkout -q --detach $BASE
