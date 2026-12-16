# PLAN: publish audit EXP-U31 (stubdomain kernel network path) in the tracker (FINDINGS-EXP-U31-A2)

Problem: the finder (EXP-U31) and verifier (EXP-U31-ver) lanes are done, but nothing of theirs is in the public
tracker. Lane FINDINGS-EXP-U31 drafted the pages and was stranded on an unreachable host after its round 3, with
11 blocking points open and no docs.patch delivered. This item finishes it from its round-3 drafts.

## Verdicts (the verifier wins; unchanged from the stranded lane's plan)

| # | Finding | Finder | Verifier | Published as |
|---|---|---|---|---|
| 1 | Priority VLAN tags stripped without a depth limit (CVE-2026-99805), 6.6.44 and 6.18.62 | bug:low | confirmed, no security impact shown | bug:low, tracker only |
| 2 | usbip RET_SUBMIT packet count unchecked (CVE-2026-31607), full flavor 6.6.44 | bug:mid | confirmed, lowered to bug:low | bug:low, tracker only |
| 3 | An R4.3 kernel update needs xen_privcmd.unrestricted | bug:low | maintenance note, shipped packages fine | no tag, tracker only |
| 4 | xen-netfront skb leak (CVE-2026-99057) | bug:low | DoS only, duplicate of EXP-U24-01 | bug:low, already in tracker |

No finding is a security issue, so there are no advisory pages.

## Layout (decided; critiqued in FINDINGS-EXP-U31 rounds 2 and 3)

Option C of the stranded lane's plan: one proof folder,
proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/, with one README section per
tested claim, plus docs/audits/exp-u31-2026-12-14.md. Finding 4 links the existing EXP-U24 proof folder. GPT 6.3
Astra, Gemini 4 Neon and Gemini 4 Carbon all chose C in round 2 (and Astra and Neon again in round 3): four folders
would copy the same bare-metal and nested logs, and advisory pages would claim a security kind the evidence lacks.
The tracker's sibling page docs/audits/exp-u46-2026-12-14.md has the same shape.

## What this item changed (see PRIOR-ROUND3-RESPONSES.md for each point)

- Every cited line, count and quote was checked against the files as published; EVIDENCE.md quotes them.
- New own checks: source/clean-paths-check.log (16 Dec: R4.3 rootfs, libvirt template, dom0 USB proxy, usb-import,
  submodule pins, BusyBox version, both branch heads) replaces the stranded lane's lost log of that name;
  source/kernel-recheck.log (6.6.129 has neither XSA-482 commit; a new bridge starts with spanning tree off).
- Scrub: one upper-case lab host name left in run_bare_metal.sh line 212 is replaced like the others.
- Corrections: the fix table covers networking (xen-netfront included) and USB/IP code, not drivers/xen; the
  6.18.62 build does set the parameter in CONFIG_CMDLINE (its console line is empty, unexplained); the PV-boot poll
  at 98.0 s shows no device (vif-state=none), not state -1; the bare-metal service check used test-svc-hvm.
- Model line from the transcripts: Kimi K3.1 Pro and GPT 6.3 Astra answered the finder and verifier only with
  errors, so they did no part of either step and aren't listed for it.

## Text decisions

- Lead with the observation, then the versions, then that no finding has a security impact.
- Each finding says why it isn't a security issue (D4.2); no four-grounds block.
- Claims are stated within their evidence: "source has no limit" plus the live answers at 9 and 12 tags; "the R4.3
  test build with 6.6.164 needed the parameter", with the update advice as "should".
- Logs stay byte for byte apart from the listed name replacements and three named excerpts.

## Council

Prose rounds only (the plan was critiqued in the stranded item's rounds 2 and 3): artifacts are the two pages as
published; context is this plan, EVIDENCE.md and PRIOR-ROUND3-RESPONSES.md. The 1.7 MB docs.patch is not sent:
in FINDINGS-EXP-U31 round 1 every critic timed out or returned nothing on it.

Decision: option C, the two pages as written in this item.
