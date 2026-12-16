# RESPONSES, round 1 (plan), RESUBMIT-V3-app-linux-pdf-converter-PR-67

Author: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra.
`git diff --shortstat origin/main` before this round: 2 files changed, 18 insertions(+), 1 deletion(-); after: the same (tree e8cf9ca0e06398ab840eeddf0ba3ec38f33a1f4c unchanged; only the fix commit's message changed).

## BLOCKING

1. Existing directory named after the original in the archive. **Rejected, with a limit recorded in FACTS.md.** I reproduced the difference on Python 3.12.3 (`Path.rename` raises `IsADirectoryError`; `shutil.move` gives `arch/doc.pdf/doc.pdf`). The client already moves the trusted output with `shutil.move` in the same `Job._start()` (client.py:730-735), so the output has had these semantics all along. Matching them for the original is consistency, not a new behaviour. The case needs a directory named like the PDF inside `~/QubesUntrustedPDFs`; the result is that the original is archived one level deeper instead of the job failing, with no data lost. Guarding it would add code for a case nobody reported, against the repository's preference for the plain stdlib construct (guide section 2, marmarek on #35 and #47; "no one-call wrappers", #44). FACTS.md now lists it under Limits so the writer can decide whether it earns a clause.

2. Option B keeps non-EXDEV rename errors. **Rejected with evidence; plan wording fixed.** In `_start()` the archive step runs only after the trusted output was moved into `self.path.parent` (client.py:730-735), so that directory is writable by then. The remaining non-EXDEV rename failures are EISDIR (point 1), a full or read-only archive directory (the copy fails too, nothing changes), and a sticky directory holding a file owned by another user (copy lands in the archive, unlink fails, the job reports the error and the original stays). None loses data: a same-name archive entry is overwritten exactly as the successful same-filesystem rename already does (proof case R4, "overwrites" on main). B would add a try/except with copy and unlink, about six lines that duplicate `shutil.move`, for these corner cases. PLAN.md now says: "B keeps rename errors other than EXDEV, but needs its own copy and unlink code." Choice stays A.

3. Trace layout. **Accepted.** The body will have the bold `Testing and verification` fold first (environment, results, normal use, untested scope, proof link), then one plain fold per run with only the decisive lines: before (main), after (this branch, including the home-directory regression lines from the same run) and unit tests. PLAN.md updated.

4. Proof scope. **Accepted, checked; no new Qubes run needed.** Recorded in DECISION.md and FACTS.md:
   - The proof's patch (`patch/0001-client-archive-originals-stored-on-another-filesyste.patch`, built by `scripts/build.sh` and used by `scripts/unit.sh`) applied to main 7ea66b6 gives tree e8cf9ca0e06398ab840eeddf0ba3ec38f33a1f4c, the same as the revised branch head. The RPMs and unit runs in the proof therefore tested this tree.
   - This lane, as a non-root user (`nobody`), with the CI command: base 95 tests OK; fix commit 95 OK; head 96 OK; head with client.py reverted to main: 96 run, 1 error, `OSError: [Errno 18] Invalid cross-device link` in `TC_Archive`. pylint with `.pylintrc`: the same single `no-member` on `magic.detect_from_filename` in server.py on base and head (the guide notes it; nothing new).
   - Every claim in FACTS.md is in the proof README table or its logs. The implementation is unchanged (points 1 and 2 rejected), so the installed-package proof holds.

## NON-BLOCKING

5. Keep the fix in `Job._archive()`, no packaging or caller changes. **Agreed**, that is the plan.
6. Fix commit before the test commit; `client:`/`tests:` subjects. **Agreed.** PLAN.md now attributes the separation to the user's 15 Dec rule, with 686f737 only as the naming example.
7. Keep `TC_Archive`; consider `TC_00_PDFConverter`. **Partly agreed.** The unit test stays. An integration test is out of scope: `TC_00_PDFConverter` has no fixture with two filesystems, and adding one is new machinery nobody asked for (C3.2); the live run on the installed RPM covers the real crossing.
8. Fix commit leads with the function name and says "default templates". **Partly accepted.** I changed "(a tmpfs in the default templates)" to "(a tmpfs in Fedora templates)", since the proof only shows Fedora 44. The opening with the function name stays: maintainers' bodies in this repository start with the mechanism too (686f737 opens "'timeout' command sends a signal to qvm-convert-pdf"; #66 starts with the modules). The "trusted PDF already written" claim is in the logs (`/tmp/doc.trusted.pdf` listed after the failure on main).
9. Verification wording. **Accepted** in FACTS.md: "Archiving failed across filesystems with both the default and an explicit archive directory"; "the new test fails against main and passes with the fix". No internal case names (A1, R4) go into the text.
10. Keep symptom, cause and reason visible; normal use and untested scope in the fold; no case IDs. **Agreed.**
11. Title and `[bug:low]`. **Agreed**, unchanged.
12. Revision without a reply; re-check threads before submission. **Agreed.** Snapshot of 2026-12-16T05:11Z shows no reviews and only the codecov bot comment; the judge re-checks live.
