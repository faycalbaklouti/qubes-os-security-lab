Shape round (round 4), BEN-11415-FIX.

The tree that would ship: 448417784ed0aec99668919ade69992e9e74c1d7 (commit 0bff1b286a9c11a02ecf1f552d6a374e537403b6 on
base c085d776c499618cffbb4de062a43c39dd85920d, QubesOS/qubes-antievilmaid main). The artifacts are its patch and
the whole changed file etc/grub.d/19_linux_xen_tboot at that tree. The commit was written by claude-opus-5-5; the
critics of this round should come from other families.

The packaged script of this tree was tested end to end on R4.4 and R4.3 (round-3 context): 0 warnings, grub.cfg
byte-identical in eight /boot layouts, the three arms, the GRUB 2.14 library simulation. Order checks against
the old helper: 0 differences and no lost names for the Xen and kernel names Qubes installs, including .old
copies and ~debug files.

Decided in earlier rounds (see round-3 RESPONSES.md): sort once with for loops as upstream 32d97497 does; the two
sort pipelines stay inline as in that commit; reversible '.~1'/'.~2' markers; tac instead of -r for GRUB 2.06;
whole-path order for names Qubes doesn't install; xen-*.config filtering and the empty-Xen if block stay as
they are (separate follow-ups).
