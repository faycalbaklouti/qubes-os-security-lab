for i in $(seq 1 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 10; done
cd /var/tmp/l2e-tpl && qvm-template install qubes-template-debian-13-xfce-4.3.0-202609140233.noarch.rpm
qvm-clone debian-13-xfce e2e-l2-deb && qvm-prefs e2e-l2-deb netvm "" && echo CLONED
