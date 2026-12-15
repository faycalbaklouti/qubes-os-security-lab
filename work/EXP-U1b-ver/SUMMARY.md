# EXP-U1b-ver: verification of EXP-U1b findings

Live Qubes OS 4.3.2 lab dom0, boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, Xen 4.19.6. Stock
`qubes-core-admin-client`/`python3-qubesadmin` 4.3.36-1.fc41, `qubes-core-dom0-linux` 4.3.26-1.fc41,
`qubes-rpm-oxide` 0.2.9-1.fc41 (another lane's swap of admin-client was reverted before my before-runs;
installed `qvm_template.py` hash equals tag v4.3.36). Upstream heads checked 12 Dec: admin-client main
`9bd168a`, admin-linux main `f2120f6`. KSM not relevant (no timing or memory claims). Patched code ran
from `PYTHONPATH` copies; no installed file was changed; `rpm -V` clean at the end. All throwaway qubes
(`u1bver-a/-b/-legit/-upd/-uvm`), the tmpfs, `/home/user/u1bver`, the empty `~/.cache/qvm-template`
created by the test and the test qubes' dom0 logs were removed. Nothing posted on GitHub or Matrix.

| ID | Verdict | Upstream action | Proof |
|---|---|---|---|
| EXP-U1b-01 (symlinks in template packages) | CONFIRMED_E2E (core); `..` name and `validate_ip('1')` parts REFUTED as noise | PR queued, suggested `[sec:low]` | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9887ef4908fbe99a6cdfe25eaf3edaa8e15a0dcf/proofs/QubesOS__qubes-core-admin-client__qvm-template-regular-files/README.md) |
| EXP-U1b-02 (qubes-vm-update) | DOWNGRADED: `/tmp` leak CONFIRMED_E2E (tiny); unbounded output part already fixed on main (5072bfb); 0664 guest log dropped | low-value PR queued with `not_before` pacing, judge may drop | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b82e73a93ca2844df003124d6943ec724919e96b/proofs/QubesOS__qubes-core-admin-linux__vmupdate-agent-archive-cleanup/README.md) |
| EXP-U1b-03 (download overrun) | DOWNGRADED: overrun confirmed live, but main already checks free space up front (8ccf850), only during a user-started download, O_TMPFILE space freed on ENOSPC | not submitted, tracker record only | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/70bde6ce9368203f0d52c0e1a0ce7671cba2d488/proofs/QubesOS__qubes-core-admin-client__template-download-overrun/README.md) |

Key lines:

- 01 before (4.3.36 and main): `canary-a: 512 bytes` after starting at 1984; case B `exit status: 0`,
  `qube u1bver-b: EXISTS (TemplateVM)`, `root volume first 1 MiB == dom0 file canary-b: YES`.
- 01 after: `contains 'var/lib/qubes/vm-templates/u1bver-a/root.img.part.00', which is not a regular file
  or directory.` / `ERROR: Failed to extract u1bver-a template`, canary 1984 bytes, no qube created.
- 01 regression: normal package installs on 4.3.36 and fix, root sha256 `c6156fde...` both times.
- 02 before: `count=2` dirs `agent.tar.gz` (91246 B on 4.3.26, 44123 B on main); after: `count=0`, `OK`.
- 03 before (4.3.36 and main): announced 8388608, peak 66351104 / 66830336 bytes, `No space left on device`,
  then `0 bytes used, files: 0`.

Code: `cac/` branch `qvm-template-regular-files` (2d45db8, on 9bd168a; merges cleanly with our #540),
`cal/` branch `vmupdate-agent-archive-cleanup` (cda3a83, on f2120f6). Both unsigned; the judge signs.
Queue items: `JUDGE-QUEUE/items/EXP-U1b-ver-qvm-template-regular-files-pr.json`,
`JUDGE-QUEUE/items/EXP-U1b-ver-vmupdate-agent-archive-pr.json`.

Lane limitation: the separate maintainer-view and clarity reviews (rules 6b, 7d, 7e) and the
priority judge were not run by a different agent here (lanes can't start subagents); the judge
queue does that.
