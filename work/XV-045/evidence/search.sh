#!/bin/sh
cd /srv/qubes-lab/tracker || exit 1
echo "tracker HEAD: $(git log -1 --format='%h %cd' 2>/dev/null)"
for t in pxm_to_node update_iommu_mac tboot_gen_frametable tboot_gen_domain __node_distance slit_valid pci_mmcfg_reserved pci_mmcfg_arch_disable get_argv get_parent_handle read_section free_cfg wstrcpy ebmalloc pe_find_section inflate_codes perform_gunzip inflate_stored elf_load_bsdsyms elf_parse_bsdsyms elf_set_xdest elf_call_log_callback; do
  n=$(grep -rIl --exclude-dir=.git -e "$t" . 2>/dev/null | grep -v -E 'wave-setup|XEN-WAVE|build.log|/meta/|scope.tsv|functions/' | head -8 | tr '\n' ' ')
  echo "TRACKER $t: $n"
done
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
for t in pxm_to_node update_iommu_mac tboot_gen_frametable tboot_gen_domain __node_distance slit_valid pci_mmcfg_reserved pci_mmcfg_arch_disable get_argv get_parent_handle read_section free_cfg wstrcpy ebmalloc pe_find_section inflate_codes perform_gunzip inflate_stored elf_load_bsdsyms elf_parse_bsdsyms elf_set_xdest elf_call_log_callback; do
  n=$(grep -l -e "$t" */FINDINGS.md */VERIFY.md */VARIANTS.md */NOTES.md */notes/*.md 2>/dev/null | grep -v -E '^XF44-03(4[4-9]|5[0-4])/' | head -12 | tr '\n' ' ')
  echo "LANES $t: $n"
done
