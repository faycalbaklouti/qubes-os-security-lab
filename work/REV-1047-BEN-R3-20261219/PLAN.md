# PLAN: REV-1047-BEN-R3 (ben-grande's comment 7861139845 on QubesOS/qubes-core-admin#1047, 19 Dec 04:53 UTC)

## Problem
ben asked for three things on the draft PR (head b66215b5, tree 2cd66334): (1) "ext/block: look attachments up once per
device listing" looks sane, nothing to do; (2) squash "Cache libvirt device nodes", "Cache PCI devices", "ext/pci: keep
the PCI device caches in step with qubes" and "ext/pci: keep only the node XML of a PCI device" into one commit with a
message that covers all of them; (3) a results table with "creating cache" and "with cache" columns, since some
timings may be slow only on the first run.

## Squash
Options:
1. One commit with the tree of 9065e9fa on top of 70f89652, authored by us with `Co-authored-by: Ben Grande`, and the
   six later commits replayed unchanged. The executor keeps someone else's authorship only on an unchanged copy of
   their commit, so a changed commit must be ours; the trailer credits ben. The repository guide (section 5) says
   Co-authored-by is used for real people, and "squash review fixes yourself, keeping separate commits only for
   separate changes".
2. Keep ben as author of the squashed commit. Rejected: the executor would hold it, and most of the final code is ours.
Choice: option 1. Subject `ext/pci: cache PCI devices and their attachments` (round 1) (the `ext/pci:` prefix that ben reviewed on our
commits; main uses `ext/block:`). The body says what was slow, what is cached and for how long, when the caches are
dropped, why the PVH skip of #855 is gone, the limit (virsh/xl changes), and credits #855.
Check: the final tree stays 2cd66334 byte for byte; range-diff shows 12 -> 9 commits, 7 "=", the block commit
differing only by its two Fixes lines, and the squashed commit's tree equal to 9065e9fa's. The
intermediate "Cache PCI devices" state with its four failing unit tests no longer exists, so the body's "Before
merging" note about it goes away (unit run at the squashed commit to confirm).

## Later asks (05:00:41 and 05:05:45 UTC)
(4) Measure with 10, 20 and 30 running qubes; lightweight domains are fine if they are real running domains.
(5) Close QubesOS/qubes-issues#10569 and #9902 from the commit messages.

## Fixes lines
Options: (a) both on "ext/block: look attachments up once per device listing"; (b) #10569 on the block commit and
#9902 on the PCI cache commit; (c) both on the PCI commit. Both issues are about USB devices on sys-usb: #10569
"qubesd takes a really long time to query and manage USB devices with multiple USB hubs", #9902 attaching a USB
device freezes the Qube Manager and the devices widget. ben's own diagnosis on #10569 (28 May) names
admin.vm.device.block.Available "the slow horse"; on main each USB storage device's block listing scans every
running qube's domain XML. The block commit removes that, and its event-cache callers (run on every QubesDB change
of a backend, which is what an attach in sys-usb produces) take the frontend from the listing instead of a second
pass. The PCI caches don't run on USB attach or USB listing. ben's 10 Sep comment on #9902 lists #855 as one of the
remaining PRs, and #1047 continues #855. Choice: (a). Form: `Fixes QubesOS/qubes-issues#N`, last lines after the
existing `For:` line (repository guide section 5: the builder's notifier counts only `Fixes `/`Closes `).
The PR body's trailer gets the same two lines (description skill D2.3). Only the message changes; the tree stays
2cd66334.

## Measurement
The table's numbers came from bench44.py: after each qubesd restart it ran one untimed listing and 3 warm-ups before
the timed runs, so "this PR" was a warm-cache number. New runs on my overlay of the kept R4.4 image, booted with
24 GiB so it holds 30 running qubes; same base scene (16 qubes defined, 8 running: dom0, sys-net, sys-firewall,
sys-usb with 50 USB storage devices, four frontends; 23 PCI devices), host KSM off, guest RAM mem-merge=off.
- Arms: main fb2b66d8 (the RPM PERF-855-BEN built with the repository's spec) and this branch (tree 2cd66334,
  built the same way).
- Levels 8, 10, 20, 30 running qubes (qvm-ls --running, dom0 included). Extra running qubes: minimal HVM
  StandaloneVMs without an OS (128 MiB, no net qube, no GUI qube): real Xen domains in libvirt and qubesd, each with a
  device-model stubdomain, that wait at the firmware's boot screen. Lighter than full qubes; their domain XML has
  the same shape for the listing code.
- Per level: arms main, branch, main, branch. Each block: 10x (restart qubesd, time until the Admin API answers,
  5 s settle, time the first `qvm-block ls`), 10x the same for `qvm-pci ls`, then one restart, one untimed listing of each command (primes
  the caches), and 20 timed later listings of each. Per arm and level: 20 creating-cache and 40 with-cache listings per command, 42 restarts.
- Report medians (min-max). Output of the listings compared between arms.
- Cache state: a restart empties the PCI caches (they live in the qubesd process); between the restart and the timed
  listing only admin.vm.List runs, and no GUI client runs in the lab's dom0. Block listings keep no cache, so their
  "creating cache" column is the first listing of a fresh qubesd; the text says so in one sentence.
- Attach path (for the two Fixes lines, round 1 point 5): at 30 running qubes, main and this branch, 10x
  `qvm-block attach`/`detach` of a sys-usb USB storage device to a qube, timed, with a concurrent `qvm-ls` loop
  whose longest call shows how long qubesd is blocked; a `qvm-usb attach` too if the USB proxy lists devices here.
  The texts say ben asked to close both issues; they don't claim the listing numbers prove the USB symptoms gone.

## Body and reply
ben's quoted table stays as it is, headings included (round 2). Beside it, in the Testing and verification spoiler,
a new table from the 19 Dec run only: rows by running qubes (8, 10, 20, 30) and command, columns main and this PR,
each "creating cache" and "with cache" (pooled median, min-max; 20 first listings after 20 restarts, and 2 starts x
20 later listings), plus qubesd restart time. One sentence: the first table's numbers are later listings (one
untimed listing and three warm-ups before the timed runs), and the two runs differ in host load and qube count.
One sentence: each block listing builds its own attachment map and main has no PCI cache, so there the first column
is the first listing of a fresh qubesd. Extra qubes: "standalone HVM qubes without an OS that wait at the firmware
screen" (128 MiB, no net qube), 38 qubes defined, dom0 counted, stubdomains not. The attach check: "I measured the
longest concurrent `qvm-ls` call during attach and detach, against idle calls on the same build", USB attach if the
proxy lists devices, otherwise stated untested. Replace the sentences about Ben's two separate commits and the
intermediate-commit failures; the unit fold gets the per-commit line of the new series. Fixes lines below the folds,
above the disclosure. Changed parts by prose_writer.py --kind pr-body, one cut-only round, style-check.
One reply (top-level comment), one sentence per request: squashed with ben as co-author; the new table and the main
finding; the Fixes lines and the commit that carries them.

## Decision (after rounds 1 and 2)
Squash option 1, Fixes option (a), measurement as above with the attach-path check, ben's table kept as is with a
same-run creating-cache table beside it (round 2), one reply.
Responses to every point: /srv/lanes/council/REV-1047-BEN-R3-plan/round-{1,2}/RESPONSES.md.
