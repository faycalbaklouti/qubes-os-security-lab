BLOCKING:
- The proposed title overstates the evidence (W4, T7) | “Fragmented UDP replies through the tunnel never reach the client qube” omits IPv4 and makes a universal claim from six observed failures. `DOCS.md` §7 and `SECURITY-WRITING.md` §4 require precise limits. | “Client qubes lose UDP replies fragmented at the IPv4 layer [bug:mid]”.
- The plan omits the disclosure | D6.12 requires the final sentence on every edited issue and a per-step model list on the linked proof page. | Include the disclosure after the trace fold. State what AI did and what, if anything, was checked by hand.
- The evidence for the repository's preference is incomplete | `PRS.md` and `ISSUES.md` study QubesOS repositories, not robur-coop. C1.3 requires linked evidence. The plan gives bare issue numbers and attributes a Qubes maintainer's advice to this repository. | Link [#19](https://github.com/robur-coop/qubes-miragevpn/issues/19), [#16](https://github.com/robur-coop/qubes-miragevpn/issues/16) and [#13](https://github.com/robur-coop/qubes-miragevpn/issues/13). Describe their format as precedent, not an explicit maintainer request. I couldn't independently verify those threads or the proof page.

NON-BLOCKING:
- The problem sentence combines the symptom and four identifiers (W11, S2, S6, T1) | Keep the symptom first. For the cause, use “After reassembly, `ingest_public` passes the original fragment to `Nat.of_ipv4` instead of the complete packet.” Link the relevant expression at the full commit SHA.
- “#25 fixes it” (W4, T6) | Use “Proposed fix: [#25](https://github.com/robur-coop/qubes-miragevpn/pull/25).” This distinguishes the proposed fix from a released one.
- Editing history versus current evidence | Remove the strikethrough, obsolete harness result and superseded diff link in place, provided the thread remains unquoted. D3.8 favors the current explanation. Retain one source permalink rather than duplicating the PR's explanation.
- Reproduction detail versus readability | Keep one issue trace fold with the tested sizes, decisive original before/after output and a permalink to the setup and full logs. Include the unfragmented control if recorded. D3.7 supports one fold; D2.6's two-tier layout applies to PRs. Avoid an untested `ping` substitute or a second test table.
- Classification | Keep `[bug:mid]` consistent with the linked fix. The reported effect is failed delivery, with no demonstrated isolation breach. `ISSUES.md` §§5–7 and `SECURITY-WRITING.md` §5 support a functional bug classification.

CHOICE: B, with the corrections above. A preserves a title that obscures the symptom. C would duplicate the custom setup without providing a tested standalone reproducer. B gives readers the affected traffic, cause, proposed fix and evidence in one place, consistent with D3.1 and D3.7.

VERDICT: blocks submission
