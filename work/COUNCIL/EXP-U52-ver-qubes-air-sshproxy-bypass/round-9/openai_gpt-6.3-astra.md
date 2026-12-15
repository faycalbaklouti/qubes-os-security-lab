BLOCKING:
- `proof-index.md`, “Real qrexec calls ... through the released v0.2.3 `relay-call` and `qubes-air-agent`” (T7, D6.9) | The shared evidence table describes both reports, but the SSH report explicitly says its observation ended at a stub. The table attributes the same execution path to both tests. `SECURITY-WRITING.md` §4 requires limits as precise as the impact. | Distinguish the two tests in the table: “The gRPC test used the released binaries. The SSH test ended at a stub.”
- `proof-index.md`, “The output of every command is unchanged” (W4, T7) | The preceding paragraph says the traces replace names and a staging path and remove a boot ID. The absolute statement conflicts with those disclosed edits. | “Apart from the substitutions and omissions listed above, the command output is unchanged.”

NON-BLOCKING:
- Title, “bypass RemoteVM policy” (W1, T7) | Name the local authorization decision explicitly. The title should stand alone without suggesting that the remote host's policy was bypassed. Keep the `Security:` prefix and priority suffix. The prefix follows the repository’s [existing issue convention](https://github.com/slchris/qubes-air/issues/2), although an outside reporter’s title does not establish maintainer preference.
- Opening paragraph (T1, T2) | Keep the affected configuration and the limits of the observation visible. Move the policy file path into the cause paragraph. `SECURITY-WRITING.md` §§2–4 favors stating the effect and scope before implementation details.
- “Its transport was the SSH service” (W9, T3) | “It used SSH.” The preceding sentence identifies the RemoteVM.
- “The file describes the second lookup in the comments on lines 31-33 and 62-65 and in note `[C1]`, and those would need correcting” (S6, T3) | “Those comments and note `[C1]` need correcting.” The preceding paragraph already links all three references.
- “Run 3, the first test policy again: both direct calls reach the SSH transport again” (T5) | Remove the second “again.”
- Evidence placement (D1.3, D2.6, D3.7) | Retain one visible example, the separate run folds, the distinction between live and offline observations, and the proof link. Keep the setup details and secondary results folded. The evidence limits matter more than matching the length of unrelated QubesOS reports.
- Final question (S5, T4) | Keep “Do you plan to keep it?” The [project’s security controls document](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/docs/security-controls.md?plain=1#L641) leaves that decision open. Do not present either outcome as an established maintainer preference.
- Disclosure and publication (D2.1, D6.12) | Keep the full model attribution despite the automatic S6 warning. Treat both unresolved link tokens as publication dependencies under `POSTING.md`, not finished links.
- Repository norms (C1.3) | The four supplied prose studies cover QubesOS repositories. Use them as editorial guidance, not evidence of slchris’s preferences. The [paired repository PRs](https://github.com/slchris/qubes-air/pull/90) and [companion PR](https://github.com/slchris/qubes-salt-config/pull/3) are more relevant precedents for cross-references.

CHOICE: Separate, cross-referenced issues in the repositories responsible for each change, with plain paragraphs and the existing title convention. This keeps the distinct evidence limits clear. Issue first is appropriate while the SSH transport decision remains open.

VERDICT: blocks submission
