#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212
show() { f="$1"; shift; for t in "$@"; do echo "##### $f :: $t"; grep -n -e "^## LEAD" "$f" | head -20; grep -n -B2 -A6 -e "$t" "$f" | head -40; done; }
show XF44-0309/FINDINGS.md pxm_to_node
show XF44-0368/FINDINGS.md tboot_gen_frametable
show XF44-0369/FINDINGS.md tboot_gen_frametable
show XF44-0290/FINDINGS.md pci_mmcfg_arch_disable
show XF44-0386/FINDINGS.md elf_set_xdest
show XF44-0231/FINDINGS.md elf_call_log_callback
show XF44-0321/FINDINGS.md perform_gunzip
show XF44-0330/FINDINGS.md wstrcpy
show XF43-0106/FINDINGS.md read_section
show XF43-0114/FINDINGS.md pe_find_section
show XV-043/VARIANTS.md wstrcpy
