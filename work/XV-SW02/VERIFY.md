VERDICT V-SW02-01: code-note
VERDICT V-SW02-02: refuted
VERDICT V-SW02-03: duplicate X43-0066-04
VERDICT V-SW02-04: code-note
VERDICT V-SW02-05: code-note
VERDICT V-SW02-06: duplicate X43-0082-06

# XV-SW02: verdicts on the variants found by the similar-code search

The six verdict lines above are the only new verdicts of this lane. Each one is explained in VARIANTS.md under its `## LEAD` line, and SWEEP.tsv and HITS.md record every search behind them. The 35 leads themselves keep the verdicts their verifiers gave.

| Variant | Location | Found under | Verdict | In one line |
|---|---|---|---|---|
| V-SW02-01 | `xen/arch/x86/hvm/mtrr.c:586` | X43-0020-06 | code-note | A stub domain can pin a cache-attribute range past the guest's address space; it changes nothing a valid range doesn't. |
| V-SW02-02 | `xen/arch/x86/mm.c:3113` | X43-0038-01 | refuted | The same plain update as X43-0040-05, but under the Qubes configuration nothing can race with it. |
| V-SW02-03 | `tools/libs/light/libxl_device.c:1706` | X43-0066-04 | duplicate X43-0066-04 | The add-side mirror of the remove-side count error in xl devd; one fix covers both. |
| V-SW02-04 | `tools/libs/light/libxl_pci.c:256` | X43-0067-02 | code-note | A missing PCI backend node crashes the toolstack; only dom0 writes those nodes. |
| V-SW02-05 | `tools/libs/light/libxl_aoutils.c:512` | X43-0067-04 | code-note | A dom0-local socketpair or fork failure makes the PV bootloader wait forever; Qubes doesn't use it. |
| V-SW02-06 | `tools/vchan/vchan-socket-proxy.c:289` | X43-0082-06 | duplicate X43-0082-06 | Another exit on a per-connection vchan error, reachable only with the unset blocking field of X43-0082-04. |

Written with AI assistance: Claude Opus 5.5 ran the searches, read every hit in the code and wrote these notes, and no person checked them by hand.
