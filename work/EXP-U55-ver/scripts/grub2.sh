#!/bin/bash
D0=/srv/e2e/u55v/d0
$D0 'ls -la --time-style=+%FT%T /boot/grub2/grub.cfg; grep -n -E "multiboot|xen_hypervisor|module2|echo.*Xen|placeholder" /boot/grub2/grub.cfg | head -12'
