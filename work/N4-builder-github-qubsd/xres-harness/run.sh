#!/bin/sh
# Harness: real compose_xresources_modifications() + _shquote() from PR #14 head a89d5cc,
# minimal stubs for qubsd helpers. Shows check-at-compose / open-at-execute TOCTOU.

H=$(cd "$(dirname "$0")" && pwd)
QBCMD=$H/../qb-cmd.pr14
W=$H/work ; rm -rf "$W" ; mkdir -p "$W/jailroot/home/alice" "$W/hosthome" "$W/hostetc"
printf 'root:$6$HOSTHASH_SHOULD_NOT_LEAK:0:0::0:0:Charlie:/root:/bin/sh\n' > "$W/hostetc/master.passwd"
printf 'XTerm*background: black\n' > "$W/jailroot/home/alice/.Xresources"

THROW() { echo "THROW $*" >&2 ; return 1 ;}
quiet() { "$@" ;}
append() { eval "$1=\"\${$1:+\${$1}
}\$2\"" ;}
eval "$(sed -n '9,18p' "$QBCMD")"
eval "$(sed -n '181,216p' "$QBCMD")"

R_MNT=$W/jailroot ; _USER=alice ; HOME=$W/hosthome ; _DPI= ; _CMDS=
# -noreset stands in for bspwm, which holds the Xephyr display open in quBSD
Xvfb :77 -noreset -nolisten tcp >/dev/null 2>&1 & XPID=$!
sleep 2
_socket=77
compose_xresources_modifications || exit 1
echo "== composed (checks passed, jail file is a regular file):"
printf '%s\n' "$_CMDS"
echo "== jail swaps its .Xresources for a symlink to a host file (between compose and execute)"
rm "$W/jailroot/home/alice/.Xresources"
ln -s "$W/hostetc/master.passwd" "$W/jailroot/home/alice/.Xresources"
echo "== execute composed commands (as qb-cmd execute_commands does: eval each line)"
printf '%s\n' "$_CMDS" | while IFS= read -r _cmd ; do eval "$_cmd" ; done
echo "== what the jail (an X client of this display) can read back:"
DISPLAY=:77 xrdb -query
kill $XPID
