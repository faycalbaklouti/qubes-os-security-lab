#!/bin/bash
# usage: tsnap.sh <tag>  -> /root/completion-20261212/templates-<tag>/<tpl>.txt
tag=$1; out=/root/completion-20261212/templates-$tag; mkdir -p $out
for t in fedora-44-xfce debian-13-xfce whonix-gateway-18 whonix-workstation-18; do
  [ -s $out/$t.txt ] && continue
  was=$(qvm-check --running $t >/dev/null 2>&1 && echo run || echo halt)
  qvm-run --no-gui -p -u root $t 'if command -v rpm >/dev/null && [ -f /etc/fedora-release ]; then rpm -qa --qf "%{NAME} %{VERSION}-%{RELEASE}.%{ARCH}\n" | sort; else dpkg-query -W -f "\${Package} \${Version}\n" | sort; fi; echo "#uname $(uname -r)"' </dev/null > $out/$t.txt 2>$out/$t.err
  echo "$t rc=$? lines=$(wc -l < $out/$t.txt)"
  [ $was = halt ] && qvm-shutdown --wait $t
done
