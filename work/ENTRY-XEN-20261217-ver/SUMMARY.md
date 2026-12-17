> Superseded (orchestrator, 2026-12-17T22:50Z): the live run of this verifier on the bare-metal host was invalidated when another lane's qubesd-stopped test destroyed its two test domains at 21:25:34 UTC. The valid verdicts for the whole XEN group are in ../ENTRY-XEN-20261217-ver2/SUMMARY.md (Claude Opus 5.5, live on Xen 4.22): FINDING-02 is bug:low, tracker note only.

# ENTRY-XEN-20261217-ver: adversarial verification of ENTRY-XEN-20261217

Internal lane note. Verifier models: Google Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) for almost all turns, Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) for about 24 turns after a Neon error, and one Claude Opus 5.5 turn that was declined (no output used). Finder `ENTRY-XEN-20261217`: Claude Opus 5.5 (169 completed turns; FINDING-01, LEAD-01, reviews R1-R20) and Gemini 4 Neon refusal fallback (50 turns; FINDING-02, FINDING-03, reviews R21-R26). So FINDING-01 and LEAD-01 got a cross-family check here; FINDING-02 and FINDING-03 did not (Gemini found them and Gemini verified them).

| Finding | Verdict | Evidence tier | Proposed kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| FINDING-02: R4.4 `xenstored` makes `@releaseDomain` readable to every domain (`258263a4fb`), so any qube gets the shutdown and destroy events of every other qube | **confirmed, scope widened** (no depth watch needed: an exact `@releaseDomain/<domid>` watch from guest userspace works, and plain `@releaseDomain` events reach guests too) | **live, nested Qubes OS R4.4** (4.4.1 Rdevel, `xen-hypervisor-4.22.0-1.18`, stock C `xenstored`; `logs/live-r44-finding02.log`) + **live bare-metal R4.3.2 control** (Xen 4.19.6-9, KSM off; `logs/live-r43-amd1bm-finding02-control.log`) + harness (`logs/xs-ver-r4*.log`) | `sec:low` | issue on `QubesOS/qubes-issues` (R4.4 regression of the XSA-115 / QSB-063 property), fix in `qubes-vmm-xen`; **held** for a cross-family review and a Claude writer | `proof-for-publish/QubesOS__qubes-vmm-xen__r44-releasedomain-world-readable/` |
| FINDING-01: R4.3 `memory_type_changed()` runs an all-pCPU `WBINVD` on every MTRR write from a guest with I/O resources | **confirmed, scope corrected**: the "fixed in R4.4" claim holds only on Intel. `X86_FEATURE_XEN_SELFSNOOP` is set only in `cpu/intel.c:104`, so on AMD R4.4 and upstream `staging` (`5ff7769ab6`) still flush every time | **live bare metal** Intel (perf host, Xen 4.19.6-9, VT-d snoop on, KSM off) and AMD Zen 5 (Xen 4.19.6-9, KSM off): `logs/bm-*-mtrr-tsrace.log`; R4.4/AMD source only (`logs/coverage-spotcheck.log` C1) | `bug:low` (DoS/performance only) | tracker only (non-security; submissions stopped since 14 Dec) | none |
| FINDING-03: R4.4 `domain_alloc_permrefs()` NULL deref on a dom0 socket `XS_SET_PERMS` with `DOMID_ANY` | **refuted as new: duplicate** of our own RFC mailed to xen-devel on 11 Dec ([lore](https://lore.kernel.org/all/<email>/)), tracker patch `patches/verified/ecosystem-xenstored-20261211/07-...`, advisory 60 row "DOMID_ANY NULL dereference". Bug itself reproduces (still in `staging` `5ff7769ab6`) | harness (`logs/xs-ver-r44-domid-any.log`) + source | `bug:low` (dom0 only) | nothing: duplicate of the mailed RFC | none |
| LEAD-01: `task_switch_load_seg()` accessed-bit `cmpxchg` loop without preemption | **downgrade upheld** (code note) | live bare metal Intel + AMD: 4 runs, 0 switches over 1 ms in control and race (`logs/bm-*-mtrr-tsrace.log`) | `bug:low` | tracker note only | none |
| Latent and known notes (`relocate_portio_handler` `=`, `hvm_next_io_handler`, RFLAGS, XSA-510, advisory 45/06, `XK-e2e2`, R4.4 XSA gap) | **confirmed**, two citation fixes (below) | source (`logs/coverage-spotcheck.log` C5-C7) | none | none | none |
| Coverage (`INVENTORY.md`, 75 rows) | **holds** on spot-check; one row needs the AMD caveat (MTRR) | source + `git ls-remote` (`logs/upstream-freshness.log`) | n/a | internal | n/a |

## FINDING-02 (confirmed, sec:low)

Security grounds, in plain words: the attacker is code running as a normal user in any unprivileged qube (an AppVM or disposable; `/dev/xen/xenbus` is `root:qubes 0660` and the default user is in `qubes`). It crosses the isolation between qubes: it learns, live, when each other qube shuts down and is destroyed, and which domid it had. Precondition: Qubes OS R4.4 (Xen 4.22, stock C `xenstored`); R4.3 is not affected. Shown: on a live R4.4 system the qube `untrusted` (domid 8) got `@releaseDomain/9` when the unrelated qube `vault` (domid 9, no network) shut down, and `@releaseDomain/10` when `work` (domid 10) did, by watching domids it guessed in advance (Qubes patch 1011 hands out domids in sequence and never reuses them). On R4.3.2 the same watcher got 0 events. No qube names, xenstore values or memory contents leak.

Decisive lines (`logs/live-r44-finding02.log`):

    dom0 XS_GET_PERMS(@releaseDomain): (3, b'n0\x00r32757\x00')
    [get_perms_release] type=3 rid=11 body=n0|r32757|            (from inside untrusted)
    21:37:43Z [EVENT] type=15 rid=0 body=@releaseDomain/9|tok_exact_9|     (vault shut down)
    21:38:17Z [EVENT] type=15 rid=0 body=@releaseDomain/10|tok_exact_10|   (work shut down)
    dom0 XS_SET_PERMS(@releaseDomain, n0): (14, b'OK\x00')
    VAULT2_DOMID=11 ... no @releaseDomain/11 event after the permission change
    Regression check vault qrexec/vchan: uid=1000(user) ...  |  untrusted-vchan-ok

R4.3.2 control (`logs/live-r43-amd1bm-finding02-control.log`): `@releaseDomain` permissions `n0`, guest `XS_GET_PERMS` gives `EACCES`, and after the victim's shutdown the watcher log has no `[EVENT]` line. (A first control attempt on the Intel bare-metal host stopped on "Got empty response from qubesd" while creating qubes; `logs/live-r43-perf2bm-finding02-control.log` is kept as a record, the AMD host run is the control.)

What I checked to refute it, and why it stands:
- Intended design: upstream `258263a4fb` (Juergen Gross, 29 Apr 2026) made the change on purpose so guests can see when peers stop. Upstream intent doesn't settle the Qubes question: Qubes treated exactly this information as a security issue before (XSA-115 in QSB-063: "A guest administrator can also use the special watches, which will cause a notification every time a domain is created and destroyed"; impact "non-sensitive domain and device lifecycle events"). R4.4 brings back the `@releaseDomain` half of what that fix closed. That is why I keep `sec` but `low`.
- Does Qubes restrict it elsewhere? No: grep over every `qubes-*` repo finds no code that sets `@releaseDomain` permissions; live R4.4 dom0 shows `n0 r32757` after boot.
- Does Qubes need guests to see it? `qubes-core-vchan-xen` `866285a` watches `@releaseDomain/<domid>` but only takes effect for privileged callers (its own comment); the stubdomain `vchan-socket-proxy` watch also ran under `n0` on R4.3. The live run with `n0` restored kept qrexec working in both qubes.
- The finder's mechanism detail is narrower than reality: Linux `xenbus_dev_frontend.c` (`xenbus_write_watch`, v6.18 496-520) forwards only path and token, so the finder's depth watch is not what reaches `xenstored` from userspace; the exact-path watch is, and it is enough.
- Duplicates: none in `docs/submissions.md`, `JUDGE-QUEUE`, tracker advisories and proofs, open `qubes-vmm-xen` PRs, or `qubes-issues` search (`logs/duplicate-check.log`, `logs/github-duplicate-check.log`).

Fix direction (for a Claude writer lane, no code written here): keep `@releaseDomain` at `{ dom0, XS_PERM_NONE }` in Qubes' R4.4 build (a `qubes-vmm-xen` patch reverting the permission part of `258263a4fb`), or set it from dom0 at boot. The `n0` permission change was tested live as a stand-in.

## FINDING-01 (confirmed, bug:low, tracker only)

| Host | No I/O resources | With one I/O-port grant | dom0 8 MiB scan, outside -> inside window |
|---|---|---|---|
| Intel Xeon (VT-d snoop control on), Xen 4.19.6-9, KSM off | 1,542,031 writes, 972 ns each | 2,255 writes, 665,399 ns each | no grant: 614 -> 762; grant: 805 -> 250 (min 146) |
| AMD Ryzen 9700X (Zen 5), Xen 4.19.6-9, KSM off | 1,449,982 writes, 1,034 ns each | 73,600 writes, 20,380 ns each | no grant: 1763 -> 1861; grant: 1573 -> 724 (min 321) |

Same XTF binary and stand-in as the finder (PVH guest with `ioports=["2e8-2ef"]`, because libxl refuses passthrough on PVH). Adversarial correction: the finder wrote that R4.4 fixes it. Upstream `2d779cabdd` skips the flush only when `X86_FEATURE_XEN_SELFSNOOP` is set, which only `cpu/intel.c` does, so AMD hosts on R4.4 and `staging` still flush on every MTRR write from `sys-net`/`sys-usb`. R4.4 on AMD was not run live. Availability only, so not security under the Qubes threat model (BRIEF: DoS-only findings are non-security). Tracker note, nothing queued.

## FINDING-03 (duplicate)

The ASan crash reproduces on unmodified R4.4 `tools/xenstored` (`domain.c:1784`, `logs/xs-ver-r44-domid-any.log`) and the code is unchanged on upstream `staging` `5ff7769ab6`. We already mailed the fix (`feature_available()`) to xen-devel on 11 Dec 2026, and advisory 60 records it as dom0-only. The finder's "zero duplicates" was wrong. Nothing queued.

## LEAD-01 (downgrade upheld)

Intel: control 64,805/65,026 switches, race 41,475/39,913, over 1 ms: 0 in all four phases. AMD: control 37,154/37,231, race 35,847/35,917, over 1 ms: 0 in all four. The loop converges; the finder's one failing perf3bm run was scheduling noise.

## Citation fixes for the finder's FINDINGS.md

- `relocate_portio_handler` is in `xen/arch/x86/hvm/intercept.c:303-325` (the `=` is on line 317), not `io.c:308`.
- `hvm_next_io_handler` is `intercept.c:260-273`, not `229-240`.
- INVENTORY MTRR row: "fixed in R4.4" needs "on Intel only".

## Freshness

`qubes-vmm-xen` `release4.3` `60777e8` and `main` `9b0525d`, `QubesOS/xen` `dev-qubes` `119f9b8f47`, `qubes-core-vchan-xen` `main` `866285a` match the finder. Upstream `xen.git` `staging` moved to `5ff7769ab6`; both `xenstored` code paths and `memory_type_changed()` are unchanged there.

## Queue items

- `judge-queue/ENTRY-XEN-20261217-ver-r44-releasedomain.json` (`new-issue`, `QubesOS/qubes-issues`, `sec:low`): **held** until (1) a cross-family review (Claude or GPT) of FINDING-02, because the finder and this verifier were both Gemini for it, and (2) a Claude writer drafts the issue text and the proof README from `planned/finding02-verifier-facts-for-claude.md`. Kept in this lane dir like the other `-ver` lanes.
- Nothing for FINDING-01, FINDING-03, LEAD-01.

## Lab hygiene

Throwaway R4.4 VM was a copy-on-write overlay of the stopped `p855` image (backing file untouched), stopped and deleted (`r44-vm/` removed). Bare-metal hosts: throwaway `e2e-xenver-*` qubes and XTF domains removed, work dirs deleted, checked clean.
