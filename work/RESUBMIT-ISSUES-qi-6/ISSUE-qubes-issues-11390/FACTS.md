# Facts for QubesOS/qubes-issues#11390 (placement: V visible, F fold, P proof or PR only, X drop)

Title kept: `qubes-builderv2: update-rpmbuildinfo hashes arbitrary paths outside the build directory [bug:low]` (tag unchanged; no kind change in SEC-KIND-XFAM/final).
Labels: C: builder, P: minor, needs diagnosis, pr submitted, affects-4.3. No comments. Linked: our open PR QubesOS/qubes-builderv2#272 ("Fixes QubesOS/qubes-issues#11390").

1. V Symptom: the RPM signing step signs the SHA-256 and size of every file a buildinfo lists, also files outside the build directory (`../outside.txt`). Source: `update-rpmbuildinfo` hashes `"$dir/$name"` for each `Checksums-Sha256` entry (main 12fc331).
2. V Who: the buildinfo is written inside the build container, so a compromised build can get hashes and sizes of files on the signing host into a signed file.
3. V Priority framing: hardening, not a security claim; such a build can already get its own RPMs signed with the same key (current body; PR #272 text says "It's a hardening fix").
4. V Steps: six shell lines, run as written on 15 Dec 13:47 UTC in the qubesos-ci:latest image against `update-rpmbuildinfo` from main 12fc331 (sha256 7cc54462...), output in run.log.
5. V Expected: the script refuses the entry and signs nothing. Source of the rule: the script's own header, "Packages referenced there are assumed to be present in the same directory".
6. V Actual: exit 0, `Signed-Checksums-Sha256:` then ` b37e50ce... 7 ../outside.txt` (run.log).
7. V Fix pointer: QubesOS/qubes-builderv2#272 (validates names; end-to-end `./qb package sign` run before and after, proof at tracker 1f68637).
8. F The full run.log of the steps above.
9. P What else the PR changes (a listed file that wasn't copied out becomes an error), symlinks, dotfiles, the unit-test counts: PR #272 and its proof.
10. X The d99ad3f container logs and the "first version of the fix" note in the current body (superseded by the PR's own end-to-end record).

Model line: attribution.json says finding unknown, verification Claude Opus 5.5, review unknown, text Claude Opus 5.5 and unknown (original title and body). New body by Claude Opus 5.5 (this lane, which also ran the reproducer); the title stays as first written by an unrecorded session; review = this council's critics.
