#!/bin/sh
cd /srv/qubes-lab/repos
echo "##### notification proxy src"; find qubes-notification-proxy -type f -not -path "*/.git/*" | grep -v -E "Cargo.lock|checksum" | xargs wc -l 2>/dev/null | sort -n | tail -25
cat qubes-notification-proxy/debian/qubes-notification-daemon.install qubes-notification-proxy/debian/qubes-notification-agent.install 2>/dev/null
grep -n -E "qubes-rpc|%files|^/" qubes-notification-proxy/rust-notification-emitter.spec.in | head -30
echo "##### UpdatesProxy handler in core-agent-linux"; grep -rn --exclude-dir=.git "UpdatesProxy" qubes-core-agent-linux --include=Makefile* --include=*.spec* --include=*.install --include=*.service --include=*.socket | head -15; ls qubes-core-agent-linux/network | head -50
echo "##### whonix NewStatus"; grep -rn --exclude-dir=.git -i "NewStatus" . 2>/dev/null | grep -v -E "^./linux|80-whonix.policy" | cut -c1-200 | head -20
echo "##### sdwdate tags"; grep -n -E "sdwdate|anon-gateway|anon-vm|whonix-updatevm|tags" qubes-core-admin-addon-whonix/qubeswhonix/__init__.py | head -40
echo "##### policy.Eval sockets"; grep -rn --exclude-dir=.git -E "policy.EvalSimple|policy.EvalGUI|policy.Ask|policy.Notify" qubes-core-qrexec --include=*.py --include=*.spec* --include=Makefile* --include=*.socket --include=*.service | grep -v tests | cut -c1-200 | head -30

