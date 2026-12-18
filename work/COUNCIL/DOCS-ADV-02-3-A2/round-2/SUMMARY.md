# Council DOCS-ADV-02-3-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 40 cuts applied, 0 not found | - | - | 115 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 81 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV-02-3-A2/round-2/cut-docs.patch` (40 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "They describe crashes and other denial of service, which Qubes OS doesn't count as a security problem, bugs that only dom0 or root inside the same qube can trigger, and hardening gaps." WITH "They cover denial of service, including crashes, which Qubes OS doesn't classify as a security issue; bugs only dom0 or root in the same qube can trigger; and hardening gaps."
- REPLACE "That folder needs a default or very common setup, a live before-and-after run on Qubes OS 4.3.2, and a finished hostile review by both review models." WITH "It requires a default or very common setup, live before-and-after tests on Qubes OS 4.3.2 and completed hostile reviews by both models."
- REPLACE "Some of these problems need an opt-in feature, such as" WITH "Some require opt-in features such as"
- REPLACE "The [bulletins section](#closest-official-qubes-bulletins-for-reports-in-this-folder) has the details." WITH "See [bulletin details](#closest-official-qubes-bulletins-for-reports-in-this-folder)."
- REPLACE "Ratings apply to the users of that software, and the ranking rule is the same as above." WITH "Ratings apply to its users. The same ranking rule applies."
- REPLACE "All 87 reports in this folder on 18 December 2026, grouped by the software the bug is in." WITH "All 87 reports as of 18 December 2026, grouped by affected software."
- REPLACE "The table names newer patches, checked with strict `git am`, that replace older ones in `patches/`. For the other reports, their own patch is still the newest." WITH "These newer patches passed strict `git am` checks and replace older ones in `patches/`. Other reports still have their latest patch."
- REPLACE "They cover the 56 reports this folder had then." WITH "They cover the original 56 reports."
- REPLACE "A compromised HVM qube can use the bugs fixed here to crash its own QEMU device model, or to read and write outside buffers inside it." WITH "A compromised HVM qube can crash its own QEMU device model or read and write outside its buffers."
- REPLACE "The device model runs in a small stubdomain of its own, and no test showed any effect on dom0, the GUI daemon or another qube." WITH "The device model runs in its own small stubdomain. No test showed an effect on dom0, the GUI daemon or another qube."
- REPLACE "Every review of the fix passed it, all of them lab-assisted, and both placement reviews of 8 December 2026 kept this bug in this folder." WITH "The fix passed every lab-assisted review. Both placement reviews on 8 December 2026 kept the bug here."
- REPLACE "these earlier statements of this page about it were withdrawn." WITH "these claims were withdrawn."
- REPLACE "A qube that serves a disk or a USB device to another qube can use the bugs fixed here to crash the receiving qube's kernel." WITH "A qube serving a disk or USB device can crash the receiving qube's kernel."
- REPLACE "Both reviews are complete, and both are model and source reviews, not live tests." WITH "Both reviews are complete. They covered models and source, not live tests."
- REPLACE "The review files call the patches `P2-01` to `P2-13`, which are `0001` to `0013` in the same order, while the table above is sorted by importance." WITH "Review IDs `P2-01` to `P2-13` correspond in order to patches `0001` to `0013`. The table ranks them by importance."
- REPLACE "After you tighten a disposable template, empty the preload queue as described under [What to do](#what-to-do)." WITH "After tightening a disposable template, [empty the preload queue](#what-to-do)."
- REPLACE "They are other bugs in the same repositories, found later in the audit, not the bugs on this page:" WITH "They concern different bugs found later in the same repositories:"
- DELETE "Applying both fails."
- REPLACE "If you use Whonix, check the status directory and set its sticky bit, as described under [What to do](#what-to-do)." WITH "On Whonix, [check the status directory and set its sticky bit](#what-to-do)."
- REPLACE "The upstream line of this page used to list" WITH "This page previously listed"
- REPLACE "There is no separate workaround: the fixes need updated packages." WITH "There is no workaround. Update the packages."
- REPLACE "Community templates aren't covered by Qubes security support, so there will be no bulletin, and that is why this page is in this folder." WITH "Community templates lack Qubes security support, so this bug gets no bulletin and belongs here."
- REPLACE "If you use one of these packages, check the conditions under [The three VPN leaks](#the-three-vpn-leaks) and apply the patch for it." WITH "If you use one, check [The three VPN leaks](#the-three-vpn-leaks) and apply the matching patch."
- REPLACE "The page is in this folder because Wyng is a third-party project that doesn't ship with Qubes OS, so it gets no Qubes bulletin." WITH "Wyng belongs here because Qubes OS doesn't ship it or issue bulletins for it."
- REPLACE "Two statements of this page are narrower now." WITH "Two claims have been narrowed."
- REPLACE "A separate check asked whether any of these bugs gives control of the instruction pointer. None does:" WITH "A separate check found no control of the instruction pointer:"
- REPLACE "They change no file modes (0 mode changes across all 58 changed files)" WITH "They preserve file modes across all 58 changed files"
- REPLACE "Later, from 12 to 16 December 2026, nine upstream pull requests for seven of these repositories were tested on Qubes OS 4.3.2, most on bare metal." WITH "From 12 to 16 December 2026, nine upstream pull requests across seven repositories were tested on Qubes OS 4.3.2, most on bare metal."
- REPLACE "The opt-in Mirage firewall let a DNS-only rule through for far more than DNS." WITH "The opt-in Mirage firewall allowed non-DNS traffic under a DNS-only rule."
- REPLACE "The container test scripts depend on container images and cached upstream tarballs that are only on the lab host, so they won't run unchanged elsewhere." WITH "The test scripts won't run unchanged elsewhere: only the lab host has the required container images and cached upstream tarballs."
- REPLACE "This page is in this folder because the tracker's bulletin folder holds only issues of a default installation, and split-gpg2 is opt-in." WITH "This report belongs here because split-gpg2 is opt-in and the tracker's bulletin folder covers only default installations."
- REPLACE "There is no pull request from this audit, because Heads requires a real-name sign-off." WITH "This audit filed no pull request because Heads requires a real-name sign-off."
- DELETE "The harness numbers above are the evidence."
- REPLACE "That exhaustion was calculated from the limit and never run live." WITH "Exhaustion was calculated from the limit, not tested live."
- REPLACE "After this report was first written, many items were run in their real environment, each linked in its section." WITH "Later tests ran in the actual environments. Each section links its results."
- DELETE "Some of these projects appeared in earlier reports in this folder."
- REPLACE "If you use `qvm-create-windows-qube`, verify the tip yourself before installing, as described under [Workarounds](#workarounds)." WITH "If you use `qvm-create-windows-qube`, [verify the tip before installing](#workarounds)."
- REPLACE "The page is in this folder because no installed Qubes OS 4.3.2 system is directly affected: `qvm-template` on an installed system already enforces signatures." WITH "This belongs here because installed Qubes OS 4.3.2 systems aren't directly affected: `qvm-template` already enforces signatures."
- REPLACE "These are community projects, not Qubes OS itself, so they are on this page." WITH "These community projects are separate from Qubes OS, so they belong here."
- DELETE "The installer bug is on Windows hosts, outside Qubes."

### Reader

1. This rewrites 20 advisories, reports 46 through 65, and reorganizes the index of 87 reports. It explains which findings affect a default Qubes installation, which require optional software, and what the tests actually demonstrated.

2. The old index says it covers 65 reports. Readers looking for problems that affect their own setup have to sort through a mixture of security bugs, reliability problems and hardening suggestions. Some reports also describe earlier claims that subsequent testing disproved.

3. The new index ranks findings separately for default installations and optional software, then lists every report by affected component. The individual reports lead with the impact, who is affected and what to do. They distinguish live results from calculations and test harnesses, give the upstream status and preserve corrections to earlier claims.

4. A finding can be serious for someone who installed an optional tool without meeting this repository's criteria for its first folder. Separating those cases helps readers decide whether to act. Keeping existing filenames also preserves links from upstream discussions.

5. I'd check three things before merging:

   - Report 49 says “These are not security vulnerabilities under the Qubes OS threat model as shown.” The next paragraph describes a demonstrated isolation break between Whonix workstations. The exception should be clear from the first statement.
   - The index says a compromised clock qube can stall calls until dom0 runs out of grant pages. Report 61 says exhaustion was calculated, not tested live. I'd keep that qualification in the index.
   - The index describes the other three Whonix profiles as fixed in report 49, but that report says the upstream pull request is still open. Can readers tell whether they need to apply a patch themselves?

6. I would have skipped these sentences because the surrounding text already makes the point:

   - “It is still worth fixing.”
   - “The other fixes are robustness and hardening.”
   - “They are still worth fixing: each is code that trusts input it shouldn't, in tools people use around Qubes.”
   - “The same ranking rule applies.”
   - “Other reports still have their latest patch.”

7. There is no section titled “Testing and verification.” I'd open “How it was shown” for findings where the distinction between a live result and a model changes what users should do. I'd leave the review records collapsed unless a claim or correction needed checking.
