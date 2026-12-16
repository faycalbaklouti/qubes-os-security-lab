#!/bin/sh
set -eu
real=$(readlink -f /usr/bin/python3)
case "$real" in
    /usr/bin/python3.[0-9]*) ;;
    *) echo "unexpected python3 target: $real" >&2; exit 1 ;;
esac
rm -f /usr/bin/python3
cat > /usr/bin/python3 <<EOF
#!/bin/sh
if [ "\$1" = "/run/qubes-update/agent/entrypoint.py" ] && [ -f /root/test_mode ]; then
    exec $real /root/test_agent.py "\$@"
fi
exec $real "\$@"
EOF
chmod 0755 /usr/bin/python3
echo "wrapper installed in $(hostname): /usr/bin/python3 -> $real"
/usr/bin/python3 -c 'import sys; print(sys.version.split()[0])'
