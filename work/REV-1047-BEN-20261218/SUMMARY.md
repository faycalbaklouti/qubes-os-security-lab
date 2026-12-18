# SUMMARY: REV-1047-BEN-20261218 (ben-grande's review of QubesOS/qubes-core-admin#1047, 18 Dec 2026)

Ben's review 6408810711 (10:31 UTC) asked, on commit 2e931e945 "vm/adminvm: add the virt_mode property", to query dom0's
mode dynamically "so this updates automatically once dom0 can become pvh" (r4976157355) and not to write "pv" in the
docstring (r4976159298). Done: the first commit now reads the mode the kernel reports in `/sys/hypervisor/guest_type`, a
new tests commit follows it, the ten later commits are unchanged. Three items are queued with "priority": "maintainer".
One tool gap blocks applying the revision: see "Blocker for the orchestrator".

## Source chosen, and why
- `/sys/hypervisor/guest_type` (Linux `drivers/xen/sys-hypervisor.c` `guest_type_show()`: "PV", "PVH", "HVM"; ABI doc
  since 4.13). It names the mode itself, needs no libvirt or Xen connection, and costs one small sysfs read.
- Rejected: libvirt (its libxl driver sets Domain-0's OS type unconditionally in `libxlAddDom0()`; live R4.4 shows
  `<type>linux</type>`), Xen domain info via `vmm.xc.domain_getinfo` (`hvm` flag set for HVM and PVH alike, so the code
  would map flags to "pv"/"pvh" literals, and it needs the VMM connection), `xl list -l` (subprocess; libxl tells PVH from
  HVM by `/libxl/<domid>/type`, which dom0 lacks).
- Shape: `@qubes.stateless_property def virt_mode(self) -> str` next to `icon` (read-only, never saved, type str), read on
  each access, no cache. Docstring: "Virtualisation mode of dom0, as reported by the kernel in
  ``/sys/hypervisor/guest_type``, or empty if it can't be read."
- Offline and unit-test case: no offline-mode branch (the read needs no VMM connection, like AdminVM.start_time's
  /proc/uptime and QubesHost.cpu_family_model's /proc/cpuinfo). On OSError (no file off Xen, or a read error) the value is
  "" (the repository's sentinel for a str stateless property without a value, as QubesVM.stubdom_uuid), which the Admin
  API answers as `default=True type=str ` and qvm-prefs prints as a blank line. No mode is invented. The first version
  raised AttributeError instead; the patch critic found that it made one more subtest fail at the intermediate
  "Cache PCI devices" commit (ben's PVH check there reads vm.virt_mode before its AdminVM check), and "" restored that
  commit to its four disclosed failures. No question to ben: this source has no connection or other trade-off.

## The new series (12 commits, base main fb2b66d8, head 87c1e5b276a2e5a0336bea0a12125aa6ee79e496, tree
6dc3a3e59e5db40359c9ea552dc7cf385ed6e2a0)
- 56f77db4 vm/adminvm: add the virt_mode property (rewritten: 10 lines in qubes/vm/adminvm.py, new message)
- 1cb23e01 tests: cover the virt_mode of dom0 (new: qubes/tests/vm/adminvm.py test_002_property_virt_mode, 17 lines)
- 01ac6e4a Cache libvirt device nodes (Ben Grande, carried; = his fe4b39ea by patch-id, author, date, message)
- 53f2ea19 Cache PCI devices, 64746f07 ext/pci: keep the PCI device caches in step with qubes, c928a6fc ext/pci: keep
  only the node XML of a PCI device, be50694f tests: cover the PCI device caches, 9a8c2115 tests: adapt block fixtures
  for online libvirt and any port, 7d576a38 ext/block: look attachments up once per device listing, 5ef29891 tests:
  cover the attachment lookup of listed block devices, bd8c8843 tests: check the frontend a listed block device
  reports, 87c1e5b2 tests: check PCI attachments after restarts: all cherry-picked unchanged (same patch-ids, authors,
  dates, messages as on the PR head; results/unit/series-check.txt in the proof).
- Bundle: bundle/qubes-core-admin-1047-virt-mode.bundle (sha256 ca82da910c1fa2691fb6a941ed325793d036570d2fc32d24ca58a48cce44e78e),
  requires fb2b66d8, ref refs/heads/device-listing-caches; verified in a repository holding only upstream main.
- Diff vs main: 8 files, +311 -54 (PR head: 7 files, +293 -54). Against the PR head only adminvm.py and its test differ.

## Tests (proof folder results/)
- Unit, CI container (Fedora 45, Python 3.15.2, pytest 9.1.1): test_002_property_virt_mode fails on main (5 failed), on
  the PR head's fixed-"pv" commit (4 failed, 1 passed) and with commit 1 reverted (5 failed); passes on the revision.
  Device and adminvm modules at each commit: pass except "Cache PCI devices" (the same 4 failures as on the PR head).
  Whole suite: the same 103 failures (139 failing ids) as the PR head and as main; 988 passed vs 987. black clean,
  pylint 10.00/10 on both files, mypy the same 3 pre-existing errors. Scratch check (not committed): GetAll of dom0 lists
  all 14 properties with the file missing or unreadable.
- Live, R4.4 nested lab (my overlay of the kept p855 image; Qubes OS 4.4.1 Rdevel, Xen 4.22.0, Linux 6.18.68; host KSM
  off), RPM built from tree 6dc3a3e5 (sha256 aa59570d...): `qvm-prefs dom0 virt_mode` "pv",
  `admin.vm.property.Get` "default=True type=str pv", GetAll 14 properties, `qvm-ls` dom0|pv, setting refused. Stock
  package: no such property. PR head package: "pv" (fixed).
- PVH dom0: not achieved live. Xen built a PVH dom0 and Linux started, but init hung probing QEMU's virtio serial
  device before the disk unlock, twice (second time with the virtio devices behind the emulated VT-d; Xen logged DMA
  faults for 00:06.0). PVH is covered by the mocked unit test only, as the texts say.
- Listings: four runs on two boots, 16 sessions (table in the proof, results/live/sessions-table.md). On a quiet scene
  this branch and the PR head list alike, pooled medians: qvm-block ls 312 ms (n=60) vs 315 ms (n=100), qvm-pci ls 760 vs
  756 ms, qvm-usb ls 162 vs 159 ms; listing and attach/detach outputs byte-identical in every session where the test qube
  stayed up. Sessions right after a disturbance (the USB hot-plug, a test qube restarting) were about 3x slower with either
  package: my session order had put a session of this branch after each of them, so run 4 reversed the order and ended with
  a probe, a PR head session right after killing and restarting a test qube, which was just as slow (qvm-block ls 1003 ms,
  block.Available 207.6 ms). The test qube's Fedora 44 kernel crashed three times (xen_blkfront BUG in negotiate_mq()) in
  bench44.py's attach/detach loop, with both packages; run 4 skipped that loop. One property check overlapped the end of
  session prhead-d (its checks after 11:22:35 void; the check was repeated alone). The PR table (main vs this PR, earlier
  boot) is unchanged; the body says the listings matched the benchmarked commits on the same boot.
- R4.3 bare metal: the property doesn't exist there (qubes-core-dom0 4.3.53 has no AdminVM virt_mode; the PR targets
  main). Read-only on perf2bm, perf3bm (Intel) and amd1bm (AMD): guest_type "PV", `xl list -l 0` "pv". No package swap,
  no lock taken, nothing restarted.

## Councils (/srv/lanes/council/, copies in COUNCIL/ on the lab host), critic GPT 6.3 Astra in every round
- REV-1047-BEN-plan r1: blocking 3 (catch every OSError, update every changed fact of the body, four arms and live
  before/after): all accepted.
- REV-1047-BEN-patch r1: blocking 1 (extra failure at "Cache PCI devices"): fixed in the owner ("" instead of raising);
  the proposed fold into ben's rebased commit rejected (ben's #855 request to keep our changes separate). r2: blocking 2
  (the four pre-existing failures: out of scope, disclosed, history question with ben; live result of the final build:
  done). r3: clean ("ready").
- REV-1047-BEN-shape r1: ship, clean, tree 6dc3a3e5 (TREE.reviewed).
- REV-1047-BEN-body r1-r3 (cut-only + reader): r1's open point came from the reader of a context diff; r2 clean; r3
  checked the one clause edited after r2 ("On the same boot, ..."), clean; final body = r3 cut text byte for byte.
- REV-1047-BEN-replies r1 (cut-only + reader): clean; both replies = cut texts byte for byte.

## style-check (checks/), every WARN answered
- Commit messages: 56f77db4 0 FAIL, 1 WARN (prefix `vm/adminvm:`: 14 subjects on main use it, Marek's included);
  1cb23e01 0 FAIL, 0 WARN.
- Shape (--kind shape, --last-review 10:31 UTC): 0 FAIL, 3 WARN, all from the earlier commits the 17 Dec shape round
  reviewed and answered there (size: the whole series; old-tests: the get_qdb fixture; private: _libvirt_domain mocks as
  on main). The earlier same-stmt WARN is gone with the fixed property.
- PR body (--kind pr-body with the title): 0 FAIL, 11 WARN, the same 11 as the posted body (lead and T1 "On main,",
  W12 single possessives, the one-sentence disclosure line), answered on 17-18 Dec; the new pieces add none.
- Replies (--kind reply): 0 FAIL, 1 WARN each (S6 on the one-sentence parenthesised disclosure, whose form is fixed). A
  first draft had a FAIL ("nested lab"); reworded before its round.
- Proof README (--kind issue): 0 FAIL, 25 WARN: W11 identifier density on lines naming the commands, files and
  functions a reviewer looks up, S6/S11 long sentences and parentheticals in the method and environment descriptions, and
  the one-sentence disclosure line. A first check had 20 FAIL (model names outside the disclosure line, "nested lab" in a
  heading); fixed by folding the per-step model table into the closing disclosure sentence and renaming the heading.

## Items queued (JUDGE-QUEUE/items/, all "priority": "maintainer")
- REV-1047-BEN-pr1047-revision (pr-revision, QubesOS/qubes-core-admin#1047, branch device-listing-caches, base main,
  head 87c1e5b2, tree 6dc3a3e5, bundle above, body_file pr/body.final.md sha256
  08f90ffc1e5a086900ad893034471b895a62091496e13e868d5049fcca8b53bb, carried_commits {01ac6e4a...: fe4b39ea...},
  pr_head_seen 52ee00ac, draft kept). The body edit rides in this item (pr-revision sets the body), so there is no
  separate pr-body-edit item; only the AdminVM list item, one verification paragraph and four unit-count lines change.
- REV-1047-BEN-reply-default (reply, in_reply_to 4976157355, depends on the revision; PROOF_URL placeholder).
- REV-1047-BEN-reply-docstring (reply, in_reply_to 4976159298, depends on the revision).
- Duplicate check: the only other item on #1047 is PERF-855-BEN-qubespr-reply (done); submissions.md lists the draft PR.

## Blocker for the orchestrator
resubmit_apply.py (pr-revision) holds every commit not authored by us ("not re-signing it"); only post_apply.py checks
carried_commits. The PR head already carries ben's "Cache libvirt device nodes", so any revision of #1047 needs either
check_carried ported to resubmit_apply.py (a reviewed tool change) or another decision. The item records
carried_commits and carried_from for that.

## Proof folder for publishing
proof-for-publish/QubesOS__qubes-core-admin__1047-virt-mode/ (README by Claude Opus 5.5; patches, results/unit,
results/live, method, review), on the lab host at
<lane dir>/proof-for-publish/QubesOS__qubes-core-admin__1047-virt-mode/ (370 files, 2.9 MB). git check-ignore against the
tracker's .gitignore: no file ignored. Scrubbed: work and lab paths and host names (method scripts, unit info.txt,
council prompts and inputs). PROOF_URL in the body and in reply-default points at its README.
- Resume fix, 18 Dec 12:27 UTC (Claude Opus 5.5): check_index.py had refused this folder for the repository-guide copy in five council `inputs/` folders, whose link `../families/core-admin.md` leaves the folder; the five copies are removed and 365 files remain (each round keeps SUMMARY.md, RESPONSES.md, PROMPT.md, the critic's answer and the reviewed artifacts, so no `inputs/` folder held only briefing material and none was removed; the `inputs/prose/` copies hold no local links and stay; PROMPT.md still names the guide path as plain text, as the record of what each critic got), the README names no removed file, all 12 local links in the 47 Markdown files resolve inside the folder, and on a scratch clone at GitHub main 5daa47e1 with the folder copied by publish_proof.py and staged, check_index.py prints PASS (88 linked issues, 7670 local review links), test_index.py passes 14 of 14 and secret_scan.py passes 366 paths (checks/check-index-proof-folder.txt; the gate's exact-secret scan needs the orchestrator's values and wasn't run); the code, commits, PR body, replies and the three items are unchanged.

## Models, per step (this session: every assistant message anthropic/claude-opus-5-5; no refusal fallback)
| Step | Model |
|---|---|
| Reading the review and the repository, source choice, plan, code and tests of both commits, commit messages | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
| Unit runs, RPM builds, R4.4 lab runs, PVH attempts, R4.3 reads, proof page, items, this summary | Claude Opus 5.5 |
| Plan, patch (3 rounds) and shape reviews, cuts and readers of the body and the replies | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| Body pieces and replies (first drafts) | Claude Opus 5.5 via prose_writer.py (MODEL.txt claude-opus-5-5) |
| Gemini | none |

## Host state and cleanup
- Lab host: my lab's dom0 powered off with the stock package back (rpm -V: only the usual /var/run/qubes mode), QEMU
  exited, the overlay dir under /srv/e2e/ deleted and my backing-file note beside the kept image removed; the kept
  p855.qcow2 was opened read-only as a backing file and is unchanged (18.2 GiB); the pqm and r43 labs of other lanes
  untouched. The host-load sampler is stopped and nbd0 (used once to restore GRUB on my overlay's /boot) is detached.
  Small lab logs are kept in <lane dir>/lab-logs/.
- Bare metal: read-only commands only; no lock taken, no package swap, nothing restarted.
- aws2: the scratch clone, its worktrees, RPM builds, unpacked lab results and scratch scripts are deleted; tmp/ keeps only
  the harness's own directories. The lane dir keeps the texts, bundle, items, checks, council inputs and the proof folder.

## Follow-ups, not submitted
- Linux xen_blkfront: a Fedora 44 test qube panicked twice in `negotiate_mq()` (BUG, from `blkback_changed()`) during
  rapid block attach and detach in the lab; guest-side, not qubesd; tracker note material, not investigated further.
- The four failures at the intermediate "Cache PCI devices" commit stay until ben answers whether he wants that commit
  back (our #1047 comment asks him).
- A live PVH dom0 check needs a lab whose dom0 doesn't depend on QEMU virtio devices (or a Xen/QEMU setup where a PVH dom0
  can drive them); bare metal with PVH dom0 support would also do.