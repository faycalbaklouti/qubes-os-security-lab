#!/bin/bash
# tM-mkimage.sh - R2-N6 in mkimage.sh, with ssh stubbed: two finalize steps at once, and the provision
# step when pgrep misses a provision.sh that setsid hasn't started yet.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase M"
H=$LOG/mkimage-harness
rm -rf "$H"
mkdir -p "$H"
lbl() { [ "$1" = new ] && echo "this round" || echo "round 1"; }
src() { [ "$1" = new ] && echo "$F/build/mkimage.sh" || echo "$F/ORIG/build/mkimage.sh"; }

echo "### Two finalize steps at once (xen44 and xen43), 40 times per script"
mkdir -p "$H/stub-finalize"
printf '#!/bin/sh\nexit 0\n' > "$H/stub-finalize/ssh"
chmod 755 "$H/stub-finalize/ssh"
for v in orig new; do
	KK=$H/kit-$v
	mkdir -p "$KK/build" "$KK/images" "$KK/keys"
	: > "$KK/keys/xenlab_ed25519"
	sed -e "s|^K=/srv/qubes-lab/xenlab\$|K=$KK|" "$(src $v)" > "$KK/build/mkimage.sh"
	echo "--- $(lbl $v): the harness copy differs from $(src $v) in:"
	diff "$(src $v)" "$KK/build/mkimage.sh"
	ok=0 lost=0 stale=0 failed=0
	for i in $(seq 1 40); do
		for n in xen44 xen43; do
			mkdir -p "$KK/build/$n"
			size=$((i * 2))
			[ "$n" = xen43 ] && size=$((size + 1))
			qemu-img create -q -f qcow2 "$KK/build/$n/work.qcow2" "${size}M"
			echo 2147483647 > "$KK/build/$n/qemu.pid"
		done
		PATH=$H/stub-finalize:$PATH bash "$KK/build/mkimage.sh" xen44 finalize > /dev/null 2> "$H/err44-$v-$i" &
		p44=$!
		PATH=$H/stub-finalize:$PATH bash "$KK/build/mkimage.sh" xen43 finalize > /dev/null 2> "$H/err43-$v-$i" &
		p43=$!
		rc44=0 rc43=0
		wait "$p44" || rc44=$?
		wait "$p43" || rc43=$?
		bad=
		for n in xen44 xen43; do
			want=$(sha512sum < "$KK/images/$n.qcow2" | cut -d' ' -f1)
			have=$(awk -v f="$n.qcow2" '$2 == f { print $1 }' "$KK/images/XENLAB.SHA512SUMS")
			if [ -z "$have" ]; then
				bad="$bad $n:missing"
			elif [ "$have" != "$want" ]; then
				bad="$bad $n:stale"
			fi
			[ ! "$KK/images/$n.qcow2" -nt "$KK/images/XENLAB.SHA512SUMS" ] || bad="$bad $n:newer-than-sums"
		done
		if [ "$rc44$rc43" != 00 ]; then
			failed=$((failed + 1))
			echo "run $i: exit codes $rc44 $rc43:$bad; stderr: $(cat "$H/err44-$v-$i" "$H/err43-$v-$i" | tr '\n' ' ')"
		elif [ -n "$bad" ]; then
			case $bad in *missing*) lost=$((lost + 1)) ;; *) stale=$((stale + 1)) ;; esac
			echo "run $i:$bad"
		else
			ok=$((ok + 1))
		fi
	done
	echo "$(lbl $v): $ok of 40 runs left both lines right; $lost lost a line, $stale left a stale or older line, $failed had a failing finalize"
	echo
done

echo "### provision while pgrep can't see the new provision.sh yet (setsid stubbed to start 2 s late)"
P=$H/provision
mkdir -p "$P/bin" "$P/root" "$P/kit/keys"
: > "$P/kit/keys/xenlab_ed25519"
# ssh runs the remote command with the remote user's shell; this stub runs it here with bash.
printf '#!/bin/bash\nexec bash -c "${@: -1}"\n' > "$P/bin/ssh"
printf '#!/bin/bash\nsleep 2\nexec /usr/bin/setsid "$@"\n' > "$P/bin/setsid"
chmod 755 "$P/bin/ssh" "$P/bin/setsid"
cat > "$P/root/provision.sh" <<'EOF'
echo "=== $(date -u +%FT%TZ) xtf: start"
sleep 4
echo "=== $(date -u +%FT%TZ) xtf: done"
echo "=== $(date -u +%FT%TZ) provision $1 finished: xtf"
EOF
for v in orig new; do
	sed -e "s|^K=/srv/qubes-lab/xenlab\$|K=$P/kit|" -e "s|/root/|$P/root/|g" "$(src $v)" > "$P/mkimage-$v.sh"
	echo "=== $(date -u +%FT%TZ) provision xen44 finished: an earlier run" > "$P/root/provision.log"
	echo "--- $(lbl $v), $(ts): provision.log ends with an earlier run's finished line"
	t0=$SECONDS
	PATH=$P/bin:$PATH bash "$P/mkimage-$v.sh" xen44 provision xtf 2>&1
	echo "[exit $? after $((SECONDS - t0)) s, at $(ts)]"
	echo "running provision.sh at that moment: $(pgrep -fc "^bash $P/root/provision.sh")"
	while pgrep -f "^bash $P/root/provision.sh" > /dev/null || pgrep -f "^/bin/bash $P/bin/setsid" > /dev/null; do sleep 0.5; done
	echo "provision.log afterwards:"
	cat "$P/root/provision.log"
	echo
done

echo "--- this round, run again while provision.sh runs: the second step waits for it and starts no other"
echo "=== $(date -u +%FT%TZ) provision xen44 finished: an earlier run" > "$P/root/provision.log"
PATH=$P/bin:$PATH bash "$P/mkimage-new.sh" xen44 provision xtf > "$H/provision-first.out" 2>&1 &
first=$!
until pgrep -f "^bash $P/root/provision.sh" > /dev/null; do sleep 0.2; done
t0=$SECONDS
PATH=$P/bin:$PATH bash "$P/mkimage-new.sh" xen44 provision xtf 2>&1
echo "[second step: exit $? after $((SECONDS - t0)) s]"
wait "$first"
echo "[first step: exit $?; output: $(cat "$H/provision-first.out")]"
echo "xtf starts in provision.log: $(grep -c 'xtf: start' "$P/root/provision.log")"
echo

echo "--- this round, a provision.sh that fails: the step fails"
printf 'echo "=== xtf: start"\nexit 1\n' > "$P/root/provision.sh"
PATH=$P/bin:$PATH bash "$P/mkimage-new.sh" xen44 provision xtf 2>&1
echo "[exit $?]"
stamp "phase M done"
