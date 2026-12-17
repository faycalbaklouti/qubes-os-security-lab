# Internal verifier handoff for the Claude writer: FINDING-02 (R4.4 @releaseDomain)

INTERNAL ONLY, written by ai-gateway/gemini/gemini-4-neon. A Claude writer drafts the issue and the proof README; a non-Gemini reviewer must confirm the finding first (finder and verifier were both Gemini).

## Facts, each with its log
- R4.4 dom0 after boot: `XS_GET_PERMS(@releaseDomain)` = `n0 r32757` (r32757 = DOMID_ANY read). R4.3.2: `n0`. (`logs/live-r44-finding02.log`, `logs/live-r43-amd1bm-finding02-control.log (proof copy: logs/live-r43-baremetal-finding02-control.log)`)
- Source: `tools/xenstored/core.c:2331-2348` (R4.4 and upstream staging `5ff7769ab6`), from upstream `258263a4fb` "tools/xenstored: allow @releaseDomain watch for all domains" (29 Apr 2026). R4.3 `core.c:2320` uses `manual_node("@releaseDomain", NULL)`.
- Guest side: in qube `untrusted` (normal user can open `/dev/xen/xenbus`, `crw-rw---- root qubes`), a 2-argument `XS_WATCH` on `@releaseDomain/<domid>` for domids guessed in advance, plus plain `@releaseDomain`. Script: `scripts/xs_guest_watch.py`.
- Events seen: `@releaseDomain/9` at vault's shutdown, `@releaseDomain/10` at work's shutdown, plus plain `@releaseDomain` events at each. R4.3.2: none.
- Mitigation stand-in: dom0 `XS_SET_PERMS(@releaseDomain, n0)` -> no `@releaseDomain/11` when vault (domid 11) shut down; qrexec in vault and untrusted kept working.
- Precedent: QSB-063 (XSA-115) impact text quoted in `logs/duplicate-check.log`.
- Why Qubes doesn't need the guest-readable node: `qubes-core-vchan-xen` `866285a` comment "Only privileged callers get that event".

## Versions
Qubes 4.4.1 (Rdevel), xen-hypervisor/xen-runtime 4.22.0-1.18.fc41, qubes-core-dom0 4.4.1-1.99, guest kernel 6.18.68-1.qubes.34. Control: Qubes 4.3.2, Xen 4.19.6-9, qubes-core-dom0 4.3.53, bare metal, KSM off.

## Not shown
No qube names or xenstore values leak; no live test of the fix as a package (only the runtime permission change); R4.4 tested in a nested VM, not bare metal.

## Publication scrubbing
Proof logs use role names (untrusted, vault, work); host names were replaced by "bare-metal-amd" / "nested-r44-lab". Model table for the proof page: finding Gemini 4 Neon; verification Gemini 4 Neon/Carbon; cross-family review, text and README to be filled in.
