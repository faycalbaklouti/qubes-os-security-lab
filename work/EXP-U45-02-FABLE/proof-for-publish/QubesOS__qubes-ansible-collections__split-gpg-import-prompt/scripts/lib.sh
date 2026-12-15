ts() { date -u +%FT%TZ; }
inq() { local q=$1; shift; qvm-run -p "$q" "$@" < /dev/null; }
inq_root() { local q=$1; shift; qvm-run -p -u root "$q" "$@" < /dev/null; }
put() { qvm-run -p "$1" "mkdir -p ~/proof && cat > ~/proof/$2" < "$3"; }
xdo() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/home/user/.Xauthority xdotool "$@"; }
