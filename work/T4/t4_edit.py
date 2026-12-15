#!/usr/bin/env python3
"""T4: link the 12 Dec qubes-issues filings and move the index checker to the 12-12 snapshot."""
import sys
from pathlib import Path

T = Path("/srv/qubes-lab/tracker")
I = "https://github.com/QubesOS/qubes-issues/issues/"


def L(n, text=None):
    return f"[{text or '#' + str(n)}]({I}{n})"


def sub(rel, old, new, count=1):
    p = T / rel
    s = p.read_text()
    if s.count(old) != count:
        sys.exit(f"{rel}: expected {count} match(es), found {s.count(old)} for: {old[:90]!r}")
    p.write_text(s.replace(old, new))


# 1. checker
sub("verification/maintainer-triage/check_index.py",
    "*range(11354, 11369), *range(11371, 11393)}",
    "1962, 11310, *range(11354, 11370), *range(11371, 11398)}")
sub("verification/maintainer-triage/check_index.py",
    '(HERE / "github-issues-2026-12-10.json")',
    '(HERE / "github-issues-2026-12-12.json")')

# 2. manifest rows
M = "docs/audit-completion-and-submission-manifest-2026-12-11.md"
sub(M, "Sent on 12 Dec 2026 after end-to-end runs: `QubesOS/qubes-issues#11393` with PR",
    f"Sent on 12 Dec 2026 after end-to-end runs: {L(11393, '`QubesOS/qubes-issues#11393`')} with PR")
sub(M, "and issues `qubes-issues#11394` (`Pages:` title) and `qubes-issues#11397` (`--password` needs `qpdf`)",
    f"and issues {L(11394, '`qubes-issues#11394`')} (`Pages:` title) and {L(11397, '`qubes-issues#11397`')} (`--password` needs `qpdf`)")
sub(M, "Sent on 12 Dec 2026: a comment on `QubesOS/qubes-issues#1962` (comment 7649654888)",
    f"Sent on 12 Dec 2026: a comment on {L(1962, '`QubesOS/qubes-issues#1962`')} ([comment 7649654888]({I}1962#issuecomment-7649654888))")
sub(M, "and a separate bug, `qubes-issues#11396` with PR",
    f"and a separate bug, {L(11396, '`qubes-issues#11396`')} with PR")

# 3. advisory 33 status (was still "pending")
A33 = "advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md"
old_status = (
    "> **Status (12 December 2026, pending):** three newer findings in these packages are confirmed but nothing has been posted yet; "
    "each waits for an end-to-end run with the patched package. ")
new_status = (
    "> **Status (12 December 2026, sent):** the newer findings in these packages were posted after end-to-end runs with the shipped and patched packages. ")
sub(A33, old_status, new_status)
sub(A33, "Planned: a `[low priority]` issue with a one-line PR. A PDF whose title contains",
    f"Filed as {L(11393)} with the one-line PR [`qubes-app-linux-pdf-converter#67`](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67), `[low priority]`. A PDF whose title contains")
sub(A33, "(reproduced live; only the title field was tested). Planned: a `[low priority]` issue without a PR. In `split-ssh`",
    f"(reproduced live; only the title field was tested): {L(11394)}, `[low priority]`, issue only. "
    f"`qvm-convert-pdf --password` fails because `qubes-pdf-converter` doesn't depend on `qpdf`: {L(11397)}, `[low priority]`, issue only. In `split-ssh`")
sub(A33, "that gap is already discussed in `QubesOS/qubes-issues#1962`, so the plan is one comment there with a tested filter after a live run. ",
    f"that gap is already discussed in {L(1962)}, so the tested filter went there as [a comment]({I}1962#issuecomment-7649654888). "
    f"A separate `split-ssh` bug, keys loaded without their `.ssh-add-option` restrictions on Fedora vaults under SELinux, is {L(11396)} with PR "
    "[`qubes-app-linux-split-ssh#3`](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3). ")

# 4. root README advisory column
sub("README.md",
    "| [`33-MEDIUM-OPTIN`](advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md) |",
    "| [`33-MEDIUM-OPTIN`](advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-opcode-filter-pdf-img-converters-and-video-companion.md), "
    f"{L(11393)}, {L(11394)}, {L(11396)}, {L(11397)}, comment on {L(1962)} |")
sub("README.md",
    "[`36-LOW`](advisories/02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md), & [`43-LOW`]",
    f"[`36-LOW`](advisories/02-outside-threat-model-worth-fixing/36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md) ({L(11395)}), & [`43-LOW`]")

# 5. proofs index
sub("proofs/README.md", "(hardening, qubes-issues#1962)", f"(hardening, {L(1962, 'qubes-issues#1962')})")

# 6. maintainer-triage README status line
R = "verification/maintainer-triage/README.md"
sub(R, "this account has opened 97 pull requests on `QubesOS/*` (80 open, 7 merged, 10 closed without merge) and 59 issues in `QubesOS/qubes-issues` (44 open).",
    "this account has opened 100 pull requests on `QubesOS/*` (83 open, 7 merged, 10 closed without merge) and 64 issues in `QubesOS/qubes-issues` (49 open).")
sub(R, "Advisory folders now hold 9 active pages in `01`",
    f"Filed on 12 December: {L(11393)}, {L(11394)} and {L(11397)} (`qvm-convert-pdf`), {L(11395)} (Qube Settings firewall) and {L(11396)} (`split-ssh`), "
    f"plus a comment on {L(1962)}. Two issues from this account aren't tracked by a finding here: {L(11310)} (dom0 kernel reinstall, closed as completed) "
    f"and {L(11369)} (a request to evaluate Xen's microarchitectural mitigation defaults). "
    "Issue metadata: [`github-issues-2026-12-12.json`](github-issues-2026-12-12.json). Advisory folders now hold 9 active pages in `01`")
print("edits applied")
