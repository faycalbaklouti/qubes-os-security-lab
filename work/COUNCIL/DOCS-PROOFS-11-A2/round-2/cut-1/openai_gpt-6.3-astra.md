REPLACE "The unpatched and the patched kernel were built from the same sources and config" WITH "Both kernels were built from the same sources and config" because the comparison already identifies the two kernels.
DELETE "The unpatched kernel is torvalds/linux `c7e6e95444f8`." because the Kernels and guests section identifies the same stock commit.
REPLACE "Review found that this was wrong:" WITH "This was wrong:" because the reason follows immediately.
REPLACE "The results on this page cover the two patches in `patches/`, not #2295." WITH "These tests cover the two patches in `patches/`, not #2295." because the shorter sentence keeps the distinction between the tested patches and the draft PR.
REPLACE "The first fold gives each scenario's commands, markers, messages and exit codes." WITH "The first fold lists commands and messages for each scenario." because the fold heading already names the markers and exit codes.
REPLACE "Two separate upstream issues share this folder. Both were shown with test harnesses that compile the real upstream source." WITH "Test harnesses compiled the real upstream source and reproduced both issues." because the two linked issues immediately follow.
DELETE "Over real Xen vchan, `main` against this branch." because the lead identifies the transport and the table labels both builds.
REPLACE "Both builds behave the same. QubesDB firewall rules sync," WITH "On both builds, QubesDB firewall rules sync," because the following results show how the builds compare.
REPLACE "Each one uses the next as its net qube, and their names in the logs end in the suffix given:" WITH "Each uses the next as its net qube. Log name suffixes are in parentheses:" because the list already identifies each qube.
DELETE "The `main` build reproduces the committed hash." because both the firewall #242 and dnshole #13 alternative records already mark the corresponding hash as the committed hash.
REPLACE "The question on point 3 is answered from the code plus a harness run against the real mirage-nat (not live)." WITH "The answer to point 3 comes from source inspection and a harness using real mirage-nat, not a live test." because it states the evidence tier directly.
DELETE "Only `qubes-firewall.sha256` conflicts. Main's file was kept, so its hash doesn't apply." because the combined-build entry under What was built explains the same conflict and its effect on verification.
DELETE "- dom0 package freshness against latest + security-testing was not re-checked." because Where it ran already states this limitation and explains why.
REPLACE "Their names in the logs end in the suffix given in parentheses." WITH "Log name suffixes are in parentheses." because the topology list identifies the qubes.
REPLACE "Two later records exist: the" WITH "Later records: the" because the two links supply the count.
REPLACE "PR #13 closes two blocklist bypasses in qubes-mirage-dnshole without breaking normal use." WITH "PR #13 closes two blocklist bypasses." because the title names the project and the final sentence specifies which normal traffic still works.
REPLACE "The probes behind each row, in the same order:" WITH "Probes in table order:" because the numbered list follows the table directly.
DELETE "The `master` build gives the same hash as that record." because the `master` entry already says its hash matches the earlier #20 record.
REPLACE "The replies the client got with the PR head have the sha256" WITH "With the PR head, the client received replies with SHA-256 hashes" because it puts the tested build first and avoids the nested clause.
REPLACE "These are the mocked-ioctl runs that [rust-vmm/rust-vmm#221](https://github.com/rust-vmm/rust-vmm/issues/221) links." WITH "[rust-vmm/rust-vmm#221](https://github.com/rust-vmm/rust-vmm/issues/221) links these runs." because the next sentence specifies which ioctls were mocked.
DELETE "The commands and timings:" because the list immediately gives the commands and timings under Results.
DELETE "The claim stays unproven, and `full-tcb/17` stays unsent." because the lead gives both verdicts and The claim identifies the unsent patch.
REPLACE "The qube's own view of its own device only." WITH "Only the qube's view of its device is affected." because the repeated possessive adds no scope information.
DELETE "A note for others:" because the following command and its result stand on their own.
