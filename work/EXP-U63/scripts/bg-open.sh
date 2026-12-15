#!/bin/bash
qvm-run -p --no-autostart -u user anon-whonix 'qvm-open-in-vm personal https://example.org; echo "(exit status $?)"' > /root/u63/step4-after.out 2>&1
