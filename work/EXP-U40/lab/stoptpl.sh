#!/bin/bash
D=/root/completion-20261212/EXP-U40
until grep -q "== fedora-44-gnome rc=[0-9]* end" $D/install-templates.log; do sleep 20; done
systemctl stop u40-tpl
echo "== labnote $(date -u +%FT%TZ): stopped template installs after fedora-44-gnome; debian-12-xfce not installed (lab CPU-starved)" >> $D/labfix.log
