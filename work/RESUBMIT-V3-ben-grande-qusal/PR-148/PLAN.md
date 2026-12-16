# Plan: rework of ben-grande/qusal#148 (code and text)

## Problem

#148 fixes three items of #147 in sys-wireguard and the audiovm policies, but in one commit that also carries an unrelated typo fix. Part of its code was written by a model whose code we may not submit. And its DNS rules go into a chain that qusal never flushes, so they pile up on every firewall reload and outlive a later `DNS=`.

## Code options

1. **Keep the head, split the commit.** Smallest effort, but it keeps the code we may not submit and the `custom-forward` defect (rules not flushed by `60-sys-wireguard-nat`).
2. **Rewrite, one commit per item, owners as below (chosen).**
   - `qvm-wireguard`: the TOFU block owns the endpoint. Read the first `Endpoint =` value with POSIX awk (`tolower`, strip a trailing comment by taking `$1`), split host and port in one `case` (bracketed IPv6 or `host:port`), then a single allow-list check: host `[0-9a-z.:-]`, port digits 1-65535. One error message. The existing "not found" check stays. About 15 changed lines instead of 37.
   - `50-sys-wireguard-var`: `custom-dnat` owns the DNS rules (`set_nft_dnat()` writes the `DNS=` case there with `iifgroup 2 <proto> dport 53`; `60-sys-wireguard-nat` flushes it on reload). Without `DNS=`, insert the same match with `drop` in that chain: 4 lines replace 2, same chain, no new chain.
   - sys-audio and sys-usb policies: the same four `admin.Events +property-{pre-,}{set,reset}_audiovm` lines as now (`_` is what qubesd queries; live run of 12 Dec showed `property-pre-set` is the only event that reaches the old audio qube when a qube leaves it).
   - Drop the `bitcoin-clinet` typo fix (not in #147): tracker note.
3. **Rewrite and also split into three PRs.** Cleanest per C1.6, but it opens new non-security PRs (stopped since 14 Dec) and makes ben review three threads instead of one he already reviewed.

Maintainer preference, evidence: ben merges PRs commit by commit with conventional titles (`git log`: `fix: dom0: ...`, `feat: sys-print: ...`; `.gitlint` uses contrib-title-conventional-commits with a 50-character title and 72-character body). ben asked on #148 for a smaller scope (SshAgent moved upstream, review of 2026-12-11T21:41Z), so a PR with less code and no unrelated change fits. CI: pre-commit (shellcheck plus 78-column check), editorconfig-checker, gitlint; no unit tests exist.

Commits (titles at most 50 characters):
1. `fix: validate WireGuard Endpoint in qvm-wireguard`
2. `fix: drop only client DNS when WireGuard has none`
3. `fix: allow audiovm property events to audio qube`
Each body says what was wrong and why, and ends `Related to #147`.

## Tests and proof

- CI checks on each commit: pre-commit hooks for the touched files, editorconfig-checker, gitlint on the range.
- Harness (stub `qvm-*` tools, pytest): main, old head and new tree; qrexec policy parser on both policy files; `nft -f` of the generated rules in a network namespace, including a reload twice (the rules must not pile up).
- End to end on a bare-metal Qubes OS 4.3.2 dom0 (perf3bm or perf2bm, lowercase policy file name): the 12 Dec script with a third arm. Arms are `main`, the new branch, and the branch with each fix reverted (that is `main` again, so the revert arm is the `main` arm run after the branch). Plus the normal-use check (`vpn.example.com:51820`, ping and TCP/443 through the netvm).

## Text options

1. Keep the 12 Dec body and edit it. It is 17 KB with a visible table and testing text mixed into the description. That is against the 15 Dec rules.
2. **New body from prose_writer.py (chosen):** three short paragraphs, one per commit, saying what broke and what changes. Then a bold "Testing and verification" fold of 3-5 sentences with the decisive before/after lines, a link to the proof page, `Related to #147`, and the disclosure sentence. ben reads code first, so the visible text stays short. Title kept: `Validate WireGuard Endpoint, fix DNS drop and audiovm events [bug:mid]` (bug: ben noted a compromised sys-wireguard can name any single endpoint, so no security impact is shown).
- No reply: all of ben's threads were answered on 12 Dec; his DNS thread is his own to-do.

## Choice

Code option 2, text option 2 (round 1, GPT 6.3 Astra chose the same). Changes after round 1: the DNS diagnosis is limited to the network-hook path (55 flushes `custom-forward` on a full reload); the endpoint parser strips comments and whitespace as wg does and has one allow-list per address form; the trees per part are `main`, `new` and that part's revert tree, with the old head kept as a separate comparison; the body keeps the PR template checklist; commit titles `fix: limit the no-DNS drop to client port 53` and `fix: let audio qubes receive audiovm events`. No README change (RESPONSES.md point 6).

## Addendum, 16 Dec 09:4x UTC: body without the checklist

The pre-judge held the item because the body ticked the repository's checklist, including "Agree to use the same license of each modified file". The orchestrator decided at 09:17Z that no text of ours ticks a box accepting a project's legal or licensing terms, and the posted #148 body has no checklist. So the body drops the whole "Contribution checklist" section and its closing line; every other line of the round-1 body stays. Round 2 of RESUBMIT-V3-ben-grande-qusal-PR-148-body is a cut-only prose round on that text, and its cut text is the final body. The title and the code tree effefb88 are unchanged, so no plan or patch round is repeated (the orchestrator's decision names only the prose round).
