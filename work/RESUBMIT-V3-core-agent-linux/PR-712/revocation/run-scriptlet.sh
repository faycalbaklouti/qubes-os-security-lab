#!/bin/bash
# Same stubs as the w2b container cases (scripts/real.sh of the proof page).
. /tree/archlinux/PKGBUILD.install
update_qubesconfig() { :; }
configure_notification-daemon() { :; }
configure_selinux() { :; }
configure_systemd() { :; }
update_finalize() { :; }
real_post_upgrade() { post_upgrade 4.3.48-2 4.3.47-1; }
