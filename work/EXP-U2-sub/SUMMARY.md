# EXP-U2-sub: clarity, maintainer-view and submission judge for EXP-U2-ver findings 01, 03, 05

12 Dec 2026. Nothing posted on Matrix. Every public action is logged in ACTIONS.md.

| Finding | Result | PR / signed SHA | Proof permalink |
|---|---|---|---|
| EXP-U2-01 usb-proxy malformed `interfaces` (qubes-issues#11339) | PR opened, `[bug:mid]` | https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66, `2fcea6ecbe568531b8976d9fceede6b59defd54e` | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md |
| EXP-U2-03 required block assignments | Scope cut to the read-only part, re-tested on bare metal, PR opened `[bug:low]` | https://github.com/QubesOS/qubes-core-admin/pull/1021, `5a27130c142c5ffadd2ff116b97b36d43aaea3b6` | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a11cde0bd004b06e66046526b533b04fc46a7807/proofs/QubesOS__qubes-core-admin__required-block-ro-and-busy/README.md |
| EXP-U2-05 `Pool.ephemeral_volatile` | HELD, tracker only | none | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7fe08766579a358bb8d9ed6c36a8cbc69d2ddef8/proofs/QubesOS__qubes-core-admin-client__pool-ephemeral-volatile/README.md |

`policy/qubesos/code-signing`: success on both PRs (key C639016166787AC6). CI pipelines were still running at the end of the lane.

## EXP-U2-01
- qubes-issues#11339 (librootorg, `P: default`, `needs diagnosis`): no comments, no maintainer reply, no linked PR. No open or closed usb-proxy PR for it. No new issue opened.
- Patch as verified (8+/4- in `core3ext.py`, one test). Matches the module's regex-at-top style; `string` is still used elsewhere; black-clean on the hunk; merges cleanly with open #59 and our #65. The tree pushed equals the tested `main` patch byte for byte.
- PR body explains why a regex instead of the issue's try/except (also turns upper-case and over-long values into unknown; real devices never send those).

## EXP-U2-03: maintainer question answered, scope changed
- `qubes/ext/pci.py` `on_domain_pre_start` raises plain `qubes.exc.QubesException` ("PCI device ... is not available") and binds the devices to pciback. It has no "in use by another qube" check. EXP-U2-ver's `DeviceAlreadyAttached` is a `QubesException` subclass and is the message the manual block path gives, so the exception choice was already consistent.
- Duplicate check found open **QubesOS/qubes-core-admin#840** (piotrbartman, active, openQA run). Its commit `f5fd46d4` "q-dev: refuse a required device that is not free at qube start" adds `device-check-available:block` + reservations in `QubesVM.start()`, which covers the "busy device stolen" half, and our handler conflicts textually with it in `block.py`. Under the "don't compete with an open PR" rule, the busy half was dropped.
- #840 does not touch `templates/libvirt/devices/block.xml`, so the read-only half stays: one template condition plus one unit test (black-formatted). No new conflicts with #840, #855, #939, #957, #970.
- Because the submitted change differs from what EXP-U2-ver ran, it was rebuilt (`qubes-core-dom0-4.3.53-1.u2sro`, only the template line on `v4.3.53`) and re-run on the bare-metal host, KSM off, same boot `ef0697c8-...`: before (stock) write lands (`GUEST-WROTE`), after `ro=1`, `Operation not permitted`, `RW-ORIGINAL`; regression R1-R5 unchanged. Swap 16:54:48-16:56:15 UTC under `/root/e2e/LOCK`, logged in SWAP.log, `rpm -V` back to baseline, `e2e-u2s-*` qubes removed. Unit: new test fails with main's template, 57/57 with the change (nested-lab dom0).
- Priority lowered to `[bug:low]`: with the busy half gone, the remaining effect needs an admin's `--required` choice and a soft read-only flag on the backend.
- Proof folder re-published with the new run first; EXP-U2-ver's combined-patch run kept in `earlier-combined-patch/`. Index row in `proofs/README.md` updated (tracker 46203ab).

## EXP-U2-05: held
The bug is real and the fix is one line, but nothing in the Qubes repositories reads `Pool.ephemeral_volatile` (`qvm-pool info` prints the raw config), so no Qubes user sees a wrong result today. The account already has more than 30 open PRs across QubesOS, and the maintainers asked for fewer, higher-value ones (ben: "Less PRs, but more quality"). It is published in the tracker with the bare-metal proof and patch, so it can be sent later, for example together with other qubesadmin storage work or when a consumer appears.

## Lane files
- AWS `EXP-U2-sub/`: `stage/` (published folders), `bm-ro/` (bare-metal logs + run script), `rpms/u2sro/` (RPM, patch, checksum), `build-ro.sh`, `run-ro.sh`, bodies `body01.final.md`, `body03.final.md`, `status.json`.
- EXP-U2-ver was only read, never changed.
