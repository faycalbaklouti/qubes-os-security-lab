#!/bin/sh
# Harness: real compose_xresources_modifications() + _shquote() from a qb-cmd file, run under dash
# with Xvfb on Linux. jexec is stubbed with `sudo chroot --userspec=65534` into the jail root
# (static busybox as the jail's cat), so the jail user's rights and the jail's own root apply.
# Usage: run.sh <qb-cmd file> <case: race|control|normal|hostfallback> <display>

QBCMD=$1 ; CASE=$2 ; DPY=$3
H=$(cd "$(dirname "$0")" && pwd)
W=$H/work-$CASE-$DPY ; rm -rf "$W" ; mkdir -p "$W/jailroot/home/alice" "$W/jailroot/bin" "$W/hosthome" "$W/hostetc"
cp /usr/bin/busybox "$W/jailroot/bin/cat"
printf 'root:$6$HOSTHASH_SHOULD_NOT_LEAK:0:0::0:0:Charlie:/root:/bin/sh\n' > "$W/hostetc/master.passwd"
case $CASE in
    control) ln -s "$W/hostetc/master.passwd" "$W/jailroot/home/alice/.Xresources" ;;
    hostfallback) printf 'XTerm*foreground: white\n' > "$W/hosthome/.Xresources" ;;
    *) printf 'XTerm*background: black\n' > "$W/jailroot/home/alice/.Xresources" ;;
esac
chmod -R a+rX "$W"

THROW() { echo "THROW $*" >&2 ; return 1 ;}
quiet() { "$@" > /dev/null 2>&1 ;}
append() { eval "$1=\"\${$1:+\${$1}
}\$2\"" ;}
jexec() {
    [ "$1" = -l ] && shift
    [ "$1" = -U ] && shift 2
    shift   # cell name
    sudo -n chroot --userspec=65534:65534 "$R_MNT" "/bin/$@"
}
eval "$(sed -n '/^_NL=/,/^'"'"'$/p' "$QBCMD")"
eval "$(sed -n '/^_shquote() {/,/^}/p' "$QBCMD")"
eval "$(sed -n '/^compose_xresources_modifications() {/,/^}/p' "$QBCMD")"

R_MNT=$W/jailroot ; _USER=alice ; CELL=testcell ; HOME=$W/hosthome ; _DPI= ; _CMDS=
Xvfb :$DPY -noreset -nolisten tcp >/dev/null 2>&1 & XPID=$!
sleep 2
_socket=$DPY
compose_xresources_modifications || exit 1
echo "== qb-cmd: $QBCMD (sha256 $(sha256sum "$QBCMD" | cut -c1-12)), case: $CASE"
echo "== composed:"
printf '%s\n' "$_CMDS"
if [ "$CASE" = race ] ; then
    echo "== jail swaps its .Xresources for a symlink to a host file (between compose and execute)"
    rm "$W/jailroot/home/alice/.Xresources"
    ln -s "$W/hostetc/master.passwd" "$W/jailroot/home/alice/.Xresources"
fi
echo "== execute composed commands (as qb-cmd exec_cmd does: eval each line)"
printf '%s\n' "$_CMDS" | while IFS= read -r _cmd ; do [ -n "$_cmd" ] && eval "$_cmd" ; done
echo "== what the jail (an X client of this display) can read back:"
DISPLAY=:$DPY xrdb -query
echo "== end"
kill $XPID
rm -rf "$W"
