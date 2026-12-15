#!/bin/bash
echo "--- A: qubesctl --dom0-only --no-color test.ping"; qubesctl --dom0-only --no-color test.ping; echo "rc=$?"
echo "--- B: qubesctl test.ping | cat -v"; qubesctl test.ping | cat -v | head -5
echo "--- C: which/what is qubesctl"; file /usr/bin/qubesctl; head -40 /usr/bin/qubesctl
echo "--- D: show_sls with pillar top enabled (stock formula), admin-global ids only"
qubesctl top.enable qvm.sys-gui pillar=True > /dev/null 2>&1; echo "pillar top enable rc=$?"
qubesctl --dom0-only --no-color state.show_sls qvm.sys-gui 2>&1 | grep -n -A12 "admin-global\|admin-local" | head -60
echo "--- E: pillar value"; qubesctl --dom0-only --no-color pillar.get qvm:sys-gui:admin-global-permissions
ls -la /srv/pillar/_tops/base/
