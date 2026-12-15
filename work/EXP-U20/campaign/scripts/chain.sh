#!/bin/bash
# Runs campaign waves 2 and 3 after wave 1, seeding each new job with corpora from
# earlier jobs so it starts from states the fuzzer has already reached.
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
cd "$D" || exit 1
wait_for() { until grep -q "== wave $1 end" logs/waves.log; do sleep 30; done; }
seed() {
  local from=$1 to=$2 t=$3; shift 3
  mkdir -p "campaign/$to/$t/corpus"
  for s in "$@"; do cp -n "campaign/$from/$s/corpus/"* "campaign/$to/$t/corpus/" 2>/dev/null; done
  echo "seeded $to/$t from $from:$* -> $(ls "campaign/$to/$t/corpus" | wc -l) inputs" >> logs/waves.log
}
wait_for w1-r43fix
for t in vga-std ehci-tablet pc-misc rtl8139 ide-hd intel-hda xhci cirrus; do seed r43fix main "$t" "$t"; done
./wave.sh w2-main 4500 main:vga-std main:ehci-tablet main:pc-misc main:rtl8139 main:ide-hd main:intel-hda main:xhci main:cirrus
seed r43fix r43fix ide-cd ide-hd
seed r43fix main ide-cd ide-hd
seed r43fix r43fix default-all vga-std ehci-tablet pc-misc rtl8139 ide-hd
seed main main default-all vga-std ehci-tablet pc-misc rtl8139 ide-hd
seed r43fix release4.3 vga-std vga-std
seed r43fix release4.3 ide-hd ide-hd
./wave.sh w3-mixed 3600 r43fix:ide-cd r43fix:lsi-scsi main:ide-cd main:lsi-scsi r43fix:default-all main:default-all release4.3:vga-std release4.3:ide-hd
echo "== CAMPAIGN-DONE $(date -u +%FT%TZ)" >> logs/waves.log
