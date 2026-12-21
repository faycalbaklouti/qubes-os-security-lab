# Council DOCS-REFRESH-20261221-0343, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round3.patch: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 43 s |
| reader docs.round3.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round3.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261221-0343/round-3/cut-docs.round3.patch` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The GUI daemon 4.3.21 of QSB-132 was still only in `current-testing` and `security-testing` on 21 December 2026." WITH "On 21 December 2026, GUI daemon 4.3.21 (QSB-132) was still only in `current-testing` and `security-testing`."
- REPLACE "Since 20 December 2026 the stable current repository has the newer kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1, so a normal dom0 update installs the fix." WITH "The newer kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1 reached stable `current` on 20 December 2026. A normal dom0 update now installs the fix."
- REPLACE "Since 20 December 2026 the stable repository has fixed kernels in all three series, such as `6.18.68-1`." WITH "Fixed kernels for all three series, including `6.18.68-1`, reached stable on 20 December 2026."
- REPLACE "The fix was backported to the 4.20 and 4.22 branches. On 21 December 2026 the 4.19 branch, the base of R4.3, had no such fix." WITH "The fix was backported to 4.20 and 4.22. As of 21 December 2026, 4.19 (the R4.3 base) still lacked it."
- REPLACE "Xen 4.19.6-9 reached the R4.3 stable repositories on 20 December." WITH "Xen 4.19.6-9 reached R4.3 stable on 20 December."
- REPLACE "The rebuilt package, `qubes-vm-gui` 4.3.22-1, reached R4.3 `current-testing`." WITH "The rebuilt `qubes-vm-gui` 4.3.22-1 reached R4.3 `current-testing`."

### Reader

1. This updates the audit’s guidance on which Qubes OS 4.3 security fixes users can install through normal updates. It also records the Arch Linux template fix reaching testing, recent upstream Xen fixes and the ongoing fwupd review.

2. The old guidance tells R4.3 users they need testing repositories for Xen and kernel fixes that are now in stable. Arch template users on stable still can't update because of conflicting dependencies. The GUI daemon fix for QSB-132 is still only in testing.

3. It updates the README, advisories and workarounds to reflect package availability on 20 and 21 December. It distinguishes the Arch package’s matching dependencies from a successful update with that package, which hasn't been tested.

4. Users can install the available fixes without enabling testing repositories unnecessarily. Keeping the original test dates also prevents readers from mistaking an earlier failure for a test of the newly released package.

5. I'd check the package versions against the linked repository records. In particular, does “or newer in the same series” include 6.18.67? The netback advisory says that upstream release lacked both fixes. I'd also check that the renamed workaround heading preserves existing links and ask for an Arch template update test with 4.3.22-1.

6. I would have skimmed these sentences:

   > GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, on 20 December at 09:53, 15:53 and 21:56 UTC, and on 21 December at 04:15 UTC.

   > On 15 December 2026 the `stable-6.18` branch of qubes-linux-kernel moved to 6.18.68, and the package 6.18.68-1 was in current-testing.

   > Linux 7.3.9 and 6.12.122 contain both fixes too, and their packages 7.3.9-1 and 6.12.122-1 were also in current-testing that day.

   > On 16 December 2026 at 01:16 UTC, 4.19.6-8 and 4.19.6-9 were in the security-testing and current-testing repositories.

   > The current repository still had 4.19.6-7.

7. Yes, but there’s no “Testing and verification” section visible here. I'd open it to check the repository evidence and see whether anyone tested the newly published Arch package, rather than the earlier local build.
