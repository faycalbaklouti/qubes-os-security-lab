# Lane H1-e2e: end-to-end test of the two mailed xenstored fixes

The two xenstored RFC patches mailed today work on a real Xen host, and the
test contradicts nothing in the sent mail. So the follow-up is a proof mail,
not a correction.

Setup: Xen and tools from xen.git `staging` `fd1959f8f6f5`, booted as dom0
(Ubuntu 24.04, Linux 6.8) in a nested KVM VM on AWS. The real xenstored
daemon was built with ASan in four variants: stock, +1, +2, and +1+2. The
guests are XTF kernels, and the stubdomain is a real Linux stubdom (Qubes
`xen-hvm-stubdom-linux` 4.3.4 binaries) driven by upstream libxl. Evidence
tier: live (nested VM), not Qubes.

| Check | stock | +1 | +2 | +1+2 |
|---|---|---|---|---|
| Real libxl + real stubdom soft reset, guest writes after reset | UAF WRITE (`handle_input` core.c:2178, freed in `domain_conn_reset`) | not run | not run | pass |
| Same, with a stand-in stub and scripted XS_SET_TARGET | UAF WRITE | pass | pass | pass |
| Guest destroyed after reset, stub keeps reading | UAF READ (`perm_allows_conn` core.c:889) | pass | UAF READ | pass |
| Guest poweroff after reset noticed by xl | no (guest left in shutdown state) | yes | no | yes |
| Normal lifecycle (create, xenstore r/w, destroy) | n/a | n/a | n/a | pass |

Extra finding, not in the sent mail: on stock (and with patch 2 alone), a
guest that soft-reset with a stubdom attached is never cleaned up after its
later poweroff. `domain->shutdown` stays set across the reused domain. Patch 1
fixes this. The follow-up mail mentions it.

Caveats: running upstream libxl with the Qubes stubdom binary needed three lab
workarounds (qemu-xen 9.1 console-2 crash, console 0 moved to xenconsoled, and
the stubdom QEMU 9.0 rejecting the `/dev/fdset/1` save file). None of them
touches xenstored. There was no non-ASan run, and the single-patch variants
only ran with the stand-in stub.

## Outputs (AWS `/srv/qubes-lab/runs/completion-20261212/H1-e2e/`)

- `proof/README.md` has the environment, versions, the real vs scripted steps, commands, the results table and the verbatim ASan lines
- `proof/raw/` has the full logs per variant and scenario (xenstored `-T` traces, ASan reports, `xl dmesg` with the guest consoles, xl logs, stubdom console)
- `proof/test-kit/` has the XTF test sources, `settarget.c`, the run scripts and the xl configs
- `proof/lab-workarounds/` and `proof/patches-under-test/`
- `followup.txt` is the draft reply to the cover letter. It is not sent.
- `results.json`

The VM disk, the cloud image, the Xen build worktree, the qemu-xen build and
the XTF clone were deleted after the run.
