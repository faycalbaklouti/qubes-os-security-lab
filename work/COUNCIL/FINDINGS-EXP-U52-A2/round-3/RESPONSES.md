# Round 3 (prose): responses

Author: Claude Opus 5.5. Result: clean (reader GPT 6.3 Astra, 0 open points; cut pass GPT 6.3 Astra, 45 cuts). This is the last round the council allows, so docs.patch ships byte for byte as this round judged it (sha256 `866173ac0353a7a2f6d822285dae857fd5fe384a8c8585858e4d128dc1757337`). No line was changed after the round.

## Cuts

All 45 cuts are rejected. None of them corrects a fact: they shorten sentences that rounds 1 and 2 already judged clean, and any change now would ship text that no round reviewed. Several would also remove a required qualification or make a claim less exact:

- "No effect on a remote host was shown." and "dom0 would still check the signature of such a build." are evidence limits.
- "The change was tested as a policy change:" states the evidence tier of the workaround.
- "The provider ... accepts both" moves the acceptance from the check, which uses qrexec's parser, to the provider itself.
- "Two provide Salt management and dom0 update downloads" is less exact than the original about what the two packages do.
- "The full output is in `work` as `policy-matrix-results.json`" names a path that doesn't exist at that level.
- "tells users to add unman's repository to dom0" drops the finding, that the repository isn't limited to his task packages.
- Delete "The bugs stay in this tracker." removes where the non-security findings went, which the notes page has to say for every finding.

The other cuts are equivalent rewordings ("Release RPM SHA-256 from log 1:", "Both policies fail closed.", "Both flaws have the same cause." and the like); they are rejected only because this is the final round.

## Reader

Answers 1 to 4: no action; they describe the patch correctly.

Answer 5:
- Whether the hand-written live policies match the shipped ones: no change. The shared proof folder's README says that the parser run on the real policy text of both repositories agrees with the hand-written test policy on the cases compared, and both advisories link that README and the parser output.
- Narrowing the opening claim of Advisory 07: no change. The first sentence says what the policy lets the qube do (send any service over the relay's SSH transport), and the same paragraph says what was shown: dom0 let two direct calls through to the transport, the transport handed them to a stub in place of `ssh`, and nothing ran on a remote host. The rating paragraph repeats that no effect on a remote host was shown.
- The six RPM signatures: answered, with a wording note. `2-task-rpm-scriptlets.txt` shows a signature with key ID `4731b36c` on all six packages, `NOKEY` because that environment had no key. In dom0, with unman's key imported, the task manager's signature with the same key ID checked `OK`, which ties the ID to unman's subkey. The notes page row says exactly that only the task manager was checked. "carry a signature with key ID `4731b36c`, the ID of unman's subkey" would be tighter wording for a later documentation refresh; SUMMARY.md lists it as a follow-up.

Answer 6, skimmed sentences: they stay. "The audit ran in three passes on 14 December 2026." and "The second pass challenged every finding." introduce the list and give the date and the role of each pass. The links to the proof README and to the audit notes stay. "Nothing else was changed." says the logs are otherwise verbatim. "The output follows them, on the same line or the next." tells a reader of the logs where a label ends and the output begins. The KSM sentence states the KSM condition, which every proof must state.

Answer 7: not applicable; these are tracker pages, not a PR.
