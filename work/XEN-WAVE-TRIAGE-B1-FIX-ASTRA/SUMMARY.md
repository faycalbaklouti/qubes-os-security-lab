# B1 internal triage, 22 December 2026

All ten findings remain low-priority bugs. None goes to the Qubes
issue tracker. Six tracker notes cover eight leads after two merges.
The other two leads belong to existing records. No report is ready to send.

| Disposition now | Count | Leads |
|---|---:|---|
| New tracker notes | 6 | X44-0021-02 with V-003-01, X44-0053-01, X44-0216-03, X44-0202-01, X44-0212-05, X44-0133-01 with X44-0159-02 |
| Existing records | 2 | X44-0130-02 under advisory 45, X44-0159-01 under V-001B-01 |
| Qubes issues or patches | 0 | The 21 December policy excludes DoS and log spam alone from upstream Xen tracking. |
| Ungated Xen reports | 0 | S3 is one conditional record for two findings, not two additional reports. |

## What determines the decision

X44-0053-01 and X44-0130-02 remain `bug:low` with no demonstrated
host stall. Both stay off `QubesOS/qubes-issues`. The current route
is `tracker-note`. Only guest-side lab evidence permits `xen-security`
under S3. A dom0 observation doesn't qualify.

| S3 finding | Present evidence | Guest evidence required |
|---|---|---|
| X44-0130-02 (A) | Nested Xen, 32-bit PVH dom0 only | Unprivileged PVH or HVM guest on the compat path |
| X44-0053-01 (B) | Source only | Unprivileged PVH or HVM guest with an emulated xAPIC page |

On Intel, `apicv=0` leaves APIC-access virtualisation enabled where
supported. The page stays `p2m_mmio_direct`. For B, the eligible
configurations are AMD hardware, nested AMD SVM or nested Intel Xen
with L0 masking `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES`. The
[fact sheet](FACTS-X44-0053-01.md) records the feature check.

X44-0216-03 needs no stub-domain compromise. Both PVH and HVM guests
control their own suspend-channel node. Only an HVM configuration
passes the soft-reset guard in these trees. See `libxl_create.c:2480`
on r44 and `:2502` on r43. The [change record](CHANGES.md) explains
why the broader PVH claim in the review isn't supported.

Xen 5.1 Step 1 is **YES** for the unprivileged HVM guest. Step 3 is
**NO** because libvirt destroys the guest on failure. At most one
small `libxl_domain_config` copy leaks per admin-initiated VM start.
Libvirt 12.8.0 handles the failure at `libxl_domain.c:582-588`.
The grade stays `bug:low`. Xen policy: no. Lab: not needed.
Route: `tracker-note`.

X44-0159-01 stays with [V-001B-01](../XV-001B/VARIANTS.md#L7).
Keep [XV-017](../XV-017/VERIFY.md#L153) alongside it, including the
duplicate at line 231. All 88/88 XV-017 turns used Claude Opus 5.5.
XV-001B mixed two model families.

## Verification and authorship

The source checks cover the VMX controls and mapping, the reset
type guard, the suspend node and the error paths on r44 and r43.
The libvirt checks used the B1 copies of `src/libxl/libxl_domain.c`
from 10.5.0 and 12.8.0. The Xen policy reference is the staging
`AGENTS.md` preserved with B1-REV. No new upstream search, live test,
patch, public text, mail, queue entry or subagent was part of this work.

| Step | Model from the lane transcripts |
|---|---|
| Original findings in XF44-0021, 0053, 0130, 0159, 0202, 0212 and 0216 | Gemini 4 Neon. XF44-0130 has nine empty Carbon error retries. |
| XF44-0133 finding | Gemini 4 Neon and Gemini 4 Carbon |
| Source verification in XV-003, 006, 014, 017, 021, 022 and 023 | Claude Opus 5.5. XV-006 used both anthropic and ai-gateway-anthropic. |
| V-001B-01 provenance | XV-001B: 22 Claude Opus 5.5 events including one error, 44 Gemini 4 Neon events. XV-017 is the independent Claude record. |
| B1 triage and second pass | Claude Opus 5.5, 82 and 39 turns |
| B1-REV review of the original pass | Gemini 4 Neon, 40 turns. This was not a review of this revision. |
| This revision: source checks, routing, writing and file validation | GPT-6.3 Astra (`openai/gpt-6.3-astra`) |
| Advisory 45 historical test and reference patch | No model identified in the B1 record |

Counts use one assistant `message_end` event per turn, not streaming
updates or duplicate end events. No fallback answered in this lane.

## File checks

`TRIAGE.tsv` is the eleven-column decision table. [TRIAGE.md](TRIAGE.md)
contains the reasoning and source locations. [CHANGES.md](CHANGES.md)
records the differences from the input. The shared fact sheet covers
both S3 rows. The original directories remain separate.

The public issue checker has no internal-record mode. Its public-only
rules reject run references, model attribution, internal paths and
the absence of a prose disclosure in a TSV. These are internal records,
not submission drafts. The TSV needs one line per lead and both source
locations together, which accounts for the S6 and S11 warnings.
The W12 warning is in an unchanged reserved-memory row.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-22T13:13Z

guide read: xen 2026-12-22T13:13Z

Written with AI assistance: GPT-6.3 Astra checked the records and revised the internal triage without manual or live testing.
