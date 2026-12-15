# Clarity judgement: QubesOS/qubes-builderv2#273

SIMPLIFIED (planned body): it had two test setups that read as one. The table header said Fedora 41/44 rpm, while the end-to-end run was Fedora 45 rpm-6.1.0, and the two "tested" sentences ("Also tested against ksparser..." and the long E2E sentence) sat apart. Now the end-to-end make results are a 3-row stock/PR table, and the earlier F41/F44 container cases are one sentence that keeps every case from the old table.

Restored a caveat the planned body dropped: the live body says "Full ISO build and install were not run". The planned body only said the Lorax assembly wasn't run. Now both are stated. Noted that make exits rc=2 (recipe "Error 1") so the table matches the trace.

Kept: lead and mechanism paragraphs unchanged, trade-offs paragraph verbatim, record link, Fixes line, both folds verbatim (long, but folded and one per run), the AI line. Only bot comments on the PR, nothing quoted.

Final body: QubesOS__qubes-builderv2__273.final-body.md (not PATCHed by this reviewer).
