# Proposed edits to advisory 20 after the live runs of 13 December 2026

File: `advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md`. The file name and folder stay. Only the orchestrator edits the tracker; this page says what to change and why. Evidence for every line is in the two published folders:

- `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/` (H02-01 part A and its fix)
- `proofs/advisory-20-remotevm-dispvm-live-verdicts/` (everything else)

## Header table

Row "Finding IDs". Replace the ratings with:

> `H02-01` part A (**confirmed live, security problem in opt-in RemoteVM setups, proposed `[sec:low]`**), `H02-01` part B (**confirmed live, bug, no security impact shown**), `H02-02` (not a bug, intended behaviour), `H02-03` (**confirmed live, bug, no security impact shown**), `H02-04` (**confirmed live for the UUID deny and for two of three prompt shapes, bug, no security impact shown**); `H02-05` refuted.

Row "Severity". Replace with:

> **MEDIUM** overall for an opt-in page. On 13 December 2026 every remaining finding was run on live Qubes OS 4.3.2 systems. Only `H02-01` part A lets a qube do something the policy or the user did not decide: in a RemoteVM setup, a qube can make its call go to another RemoteVM behind the same relay than the one picked in the dom0 prompt or set by `target=`. The other findings are real but need the rule's author or the user at the prompt to make the mistake; no attacker controls them.

Row "How it was proven". Put first:

> **Live, 13 December 2026:** all findings run on official `qubes-core-qrexec-4.3.15-1.fc41` in nested Qubes OS 4.3.2 systems (KSM on at the lab host), RemoteVM set up as in `TC_10_RemoteVM` and across two systems with the documented `qubesair.SSHProxy` script, prompt cases entered in the real dom0 dialog. Records: [fix for part A, three arms](../../proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md), [verdicts for the other findings](../../proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md).

Keep the earlier unit-test and fuzzer sentences after it, as "Earlier:".

Row "Verified `main` & `release4.3` fixes". Replace with:

> Part A: [`remotevm-transport-target-main.patch`](../../proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/patches/remotevm-transport-target-main.patch) and the [4.3 version](../../proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/patches/remotevm-transport-target-r43.patch), a two-line change with three unit tests, tested in three arms, queued as a pull request for QubesOS/qubes-issues#10914. Part B: [`remotevm-dom0-policy-source-main.patch`](../../proofs/advisory-20-remotevm-dispvm-live-verdicts/patches/remotevm-dom0-policy-source-main.patch), not sent. The earlier combined patches `h02-qubes-core-qrexec-policy-main.patch` / `-r43.patch` and `07-qubes-core-qrexec-policy-fixes.patch` are superseded and should not be sent: their GuiVM part changes intended behaviour (`H02-02`), their `@dispvm:` source part goes against the maintainers' answer on QubesOS/qubes-issues#11017 (they want a warning, not matching), and the ask-prompt part for the default disposable template is covered by the open upstream pull request QubesOS/qubes-core-qrexec#250.

## Plain-English summary

Item 1 (`H02-01`). Replace with:

> **In a RemoteVM setup, the relay qube is told to reach the qube the caller named, not the one the policy resolved (`H02-01` part A).** After an `ask` prompt or an `allow target=` redirect the two differ. Shown live: `work` runs `qvm-copy-to-vm vault-remote file`, the user picks `drop-remote` in the dom0 prompt, and the file lands in `vault`. With no target named, the call fails instead (QubesOS/qubes-issues#10914). The other system's policy still applies. Separately (part B), a dom0 service called for a RemoteVM sees the relay qube as the source; no harm from that was found.

Item 3 (`H02-03`). Add at the end:

> Confirmed live. A user reported the allow side as QubesOS/qubes-issues#11017; the maintainers answered that `@dispvm` is not meant for the source field and that the fix is a warning.

Item 4 (`H02-04`). Replace the last clause with:

> Confirmed live for the UUID deny and for two prompt shapes (a denied default disposable template, and `dom0` denied above an `@adminvm` ask rule). In the prompt cases the user has to pick the denied target. A deny for `@dispvm` above an ask rule leaves `@dispvm:<template>` in the prompt; that matches how direct calls are treated and is not a bug. The default-template shape is covered by the open upstream pull request QubesOS/qubes-core-qrexec#250.

## "Am I affected?"

Replace check 1 with:

```bash
# 1. RemoteVM setups only (H02-01):
qvm-ls --raw-data --fields NAME,CLASS | grep RemoteVM
```

Add under it:

> No output: not affected. With RemoteVMs: until the fix is installed, add an explicit `deny` rule on the calling system for each RemoteVM a qube must not reach, and on the other system allow each remote caller only for the qubes it may reach. Both were checked live. After the fix, `rerun-kit/repro-run.sh` from the proof folder prints `RESULT: PASS`.

## Section "1. RemoteVM target substitution"

Add the live result and drop the phrase "HIGH inside opt-in RemoteVM deployments" wherever it appears; the page's rating is MEDIUM for an opt-in feature, with part A proposed as `[sec:low]` upstream.

## Other tracker pages

- Root `README.md`, row for advisory 20: "How it was proven" becomes "Live on Qubes OS 4.3.2, three arms for the fix".
- `patches/verified/core-python/README.md` and `patches/third-pass/README.md`: mark the `h02` and `07` qrexec policy patches as superseded, with the reasons above.
- `reproducers/H02-01-to-04-qrexec-policy/`: keep; add a line that the live runs are in the two proof folders.
