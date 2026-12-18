# Context: PR body of QubesOS/qubes-core-admin#1047 (draft), revision answering ben-grande's review of 18 Dec
Only these parts of the posted body change (diff against the live body in body-diff.txt): the AdminVM list item
(was: - AdminVM gets a read-only `virt_mode` of "pv", as Ben asked.), one new paragraph in the Testing and verification
fold about the live virt_mode checks, four unit-test count lines, and nothing else. The rest of the body went through
three prose rounds and a reply round on 17-18 Dec and is what the maintainer has read; the orchestrator's brief limits the
rewrite to the virt_mode part. Facts: FACTS-body.md. PROOF_URL is replaced by the publisher with the proof permalink.
Round 3 checks one clause edited after round 2: "After reboot, ... matched the benchmarked commits' output and timing
range" became "On the same boot, ... matched the output and listing times of the benchmarked commits", because the
comparison is with the PR head package on the same boot (quiet sessions: qvm-block ls 312 ms vs 315 ms pooled,
qvm-pci ls 760 vs 756, qvm-usb ls 162 vs 159; byte-identical outputs), not with the table's numbers from the earlier boot.
