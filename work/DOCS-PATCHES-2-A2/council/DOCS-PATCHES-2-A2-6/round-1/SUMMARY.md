# Council DOCS-PATCHES-2-A2-6, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__post-saturation__p4-gui-x11__README.md: openai/gpt-6.3-astra | 31 cuts applied, 2 not found | - | - | 62 s |
| reader patches__verified__post-saturation__p4-gui-x11__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |
| cut patches__verified__post-saturation__p5-ipc-userspace__README.md: openai/gpt-6.3-astra | 24 cuts applied, 1 not found | - | - | 49 s |
| reader patches__verified__post-saturation__p5-ipc-userspace__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut patches__verified__post-saturation__p6-qubesd-net-whonix__README.md: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 44 s |
| reader patches__verified__post-saturation__p6-qubesd-net-whonix__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |
| cut patches__verified__post-saturation__pass2-unified__README.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 50 s |
| reader patches__verified__post-saturation__pass2-unified__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__post-saturation__p4-gui-x11__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-1/cut-patches__verified__post-saturation__p4-gui-x11__README.md` (31 cuts applied, 2 not found in the text).

### Cuts

- REPLACE "Commit 1/2 stops a qube from turning one of its own windows into an override-redirect window *inside* a window-manager frame." WITH "Commit 1/2 stops a qube from setting override-redirect on its own window *inside* a window-manager frame."
- DELETE "There the window could cover the `[qube-name]` text of its own title bar and three sides of its coloured frame."
- REPLACE "The commit also makes qubes-guid withdraw a minimized window properly when the qube unmaps it." WITH "It also makes qubes-guid withdraw a minimized window when the qube unmaps it."
- REPLACE "Commit 2/2 stops qubes-guid, and with it every window of the qube, from exiting when two root-window properties of the desktop disagree." WITH "Commit 2/2 stops qubes-guid from exiting and closing all the qube's windows when two desktop root-window properties disagree."
- REPLACE "Only a thin band in the qube's colour stays visible at the top of the window." WITH "Only a thin band in the qube's colour remains visible at the top."
- REPLACE "`qubes-guid` still draws its 2-pixel border into the window, but the window manager's frame cuts the window off, so on three sides that border is not on screen." WITH "`qubes-guid` still draws its 2-pixel border, but the window manager's frame clips it on three sides."
- REPLACE "The six files here were made for `qubes-gui-daemon` 4.3.18 and 4.3.20. Version 4.3.21 already has the fix of commit 1/2." WITH "The six files target `qubes-gui-daemon` 4.3.18 and 4.3.20. Version 4.3.21 already includes commit 1/2's fix."
- REPLACE "The run used the live lab dom0 `:0` with the default Xfce and its 31-pixel top panel." WITH "The test ran on live lab dom0 `:0` with default Xfce and its 31-pixel top panel."
- REPLACE "The earlier live [Trace 39]" WITH "Live [Trace 39]"
- REPLACE "Its `border_px` value is one 2x2 corner sample of the window, not a count of what is on screen" WITH "Its `border_px` measures one 2x2 window corner, not the visible border"
- REPLACE "The tables further down are lab-assisted (`Xvfb` on a build host) and are not part of the live claim." WITH "The tables below cover lab-assisted `Xvfb` tests on a build host, not live tests."
- REPLACE "On 8 December 2026 the six files were replaced. The first code review asked for one change in round 1, `F1`." WITH "The six files were replaced on 8 December 2026 to address `F1` from round 1 of the first code review."
- REPLACE "When `qubes-guid` took override-redirect away after a `ReparentNotify`, it changed a window that was still mapped." WITH "After `ReparentNotify`, `qubes-guid` cleared override-redirect while the window was still mapped."
- REPLACE "Both reviews passed the new files: the first code review in round 2 gave code PASS for all six, and the second review passed `6/6`." WITH "The first review gave all six files code PASS in round 2; the second passed `6/6`."
- REPLACE "Both are lab-assisted results, with the real `qubes-guid` and real window managers on `Xvfb`." WITH "Both were lab-assisted, with real `qubes-guid` and window managers on `Xvfb`."
- REPLACE "Two of the seven verified prerequisites no longer apply on the new heads. So the two verified-stack files can only be applied on the tested base, and the two `-upstream` files were rebased onto the new heads and re-tested" WITH "Two of the seven verified prerequisites no longer apply on the new heads. The two verified-stack files therefore require the tested base. The two `-upstream` files were rebased and re-tested on the new heads"
- REPLACE "Two more files carry the same series for today's heads *with* the five verified patches that still apply there (`-v4320-stack`, for version 4.3.20)." WITH "Two `-v4320-stack` files carry the same series for the 4.3.20 heads *with* the five remaining verified patches."
- REPLACE "The 5 for today's heads are the same list without `11316` and `w2-5-05`, in the same order:" WITH "For the new heads, omit `11316` and `w2-5-05` and apply the other 5 in order:"
- REPLACE "A window that is already" WITH "A window already"
- REPLACE "already done for `XGetWindowAttributes()`" WITH "for `XGetWindowAttributes()`"
- REPLACE "Accept a MapNotify sent after that query (found while re-testing fix 1)." WITH "Accept a MapNotify sent after that query."
- REPLACE "Original `verify-opus-p4` files (for provenance, sha256):" WITH "Original `verify-opus-p4` files (sha256):"
- REPLACE "S03 the P4 lane's original P4-01 reproducer (none)" WITH "S03 original P4-01 reproducer (none)"
- REPLACE "S03, the P4 lane's P4-01 reproducer" WITH "S03, the P4-01 reproducer"
- REPLACE "What changed upstream on 5 December 2026 (every other repository of this stage was unchanged at 19:03, 19:40 and 20:28 UTC):" WITH "On 5 December 2026, all other repositories in this stage were unchanged at 19:03, 19:40 and 20:28 UTC."
- DELETE "Effect on this folder:"
- REPLACE "On this setup the back-to-back T3 sequence does not reach the bad state even on plain upstream; S03, which" WITH "On plain upstream in this setup, T3 does not reach the bad state; S03, which"
- DELETE "What was checked:"
- REPLACE "About the follow-up test: it" WITH "The follow-up test"
- REPLACE "Live dom0 against container scope: [live Trace 42]" WITH "[Live Trace 42]"
- DELETE "The review records below have the details."

### Reader

1. This page documents two fixes for `qubes-gui-daemon` and the tests behind them. The window identification fix shipped in 4.3.21 in the testing repositories. The fix for a crash when desktop properties disagree is still awaiting review.

2. On 4.3.18 and 4.3.20, a compromised qube can hide its name and most of its coloured frame, making it harder for users to tell which qube owns a window. A minimized window can also remain framed after the qube unmaps it, preventing a later popup. Separately, inconsistent desktop properties can close every window belonging to the affected qube. Only a dom0 X client can create that mismatch.

3. The first commit prevents a qube from bypassing window management while its window is still framed and fixes withdrawal of minimized windows. The second keeps `qubes-guid` running when the current desktop has no corresponding work-area entry.

4. Changing override-redirect while a window is mapped can leave it without either border, so the daemon unmaps it before clearing the flag and mapping it again. Tracking the query serial lets it recognise a fresh map even when the window manager maps the window first. The text doesn't explain how the second commit handles a missing work-area entry or why that approach was chosen.

5. What work area does the daemon use when the entry is missing? Has the second commit alone been tested on 4.3.21, including recovery when the desktop properties agree again? I'd also check that readers can distinguish the December 5 test results from those for the revised files and tell which patch, if any, to apply on 4.3.21.

6. I skimmed the review history, repeated results and details of how the patch files were assembled:

   - “After this trace both reviews voted to move `P4-01` (commit 1/2) to the threat-model folder as `08-MEDIUM` and to keep `P4-02` (commit 2/2) in `47-MEDIUM`.”
   - “The files didn't change.”
   - “The six files were replaced on 8 December 2026 to address `F1` from round 1 of the first code review.”
   - “The commit also takes the optional `F2` (the `attr_serial` threshold on the normal path of `handle_map()`) and `F4` (two comments back on their functions), and its message is reworded for `F3`.”
   - “The first review gave all six files code PASS in round 2; the second passed `6/6`.”
   - “New SHA-256 sums (`SHA256SUMS.txt`): `-main` `d8cc455b3c35…`, `-r43` `78a313541138…`, `-main-upstream` `fa109dc2d550…`, `-r43-upstream` `bdcc0544a833…`, `-main-v4320-stack` `1cb8ce3aaddf…`, `-r43-v4320-stack` `e17499186a13…`.”
   - “Upstream `qubes-gui-daemon` changed after the freshness check at 13:14 UTC on 5 December 2026.”
   - “On 5 December 2026, all other repositories in this stage were unchanged at 19:03, 19:40 and 20:28 UTC.”
   - “The script stops on any other conflict shape; there was none.”
   - “Same 16 hunks in the same functions.”
   - “Two hostile code reviews from different model families passed the 6 revised files (6–8 December 2026; lab-assisted, not live).”

7. Yes, if it were available. I'd want to see which results cover the revised patches and whether the remaining crash fix was tested independently. The only collapsed section shown here is “Review records”; the test results are already visible.

## patches__verified__post-saturation__p5-ipc-userspace__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-1/cut-patches__verified__post-saturation__p5-ipc-userspace__README.md` (24 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "a USB detach that reports success without detaching" WITH "a silent USB detach failure"
- REPLACE "These patch files fix eight Qubes OS userspace repositories. Three of the fixes address real operational, integrity or resource bugs." WITH "The patches cover eight Qubes OS userspace repositories. Three fixes address operational, integrity or resource bugs."
- REPLACE "Both hostile reviews placed every item outside the Qubes security bulletin bar" WITH "Both reviews found that no item met the Qubes security bulletin criteria"
- REPLACE "The files carry the fixes from the P5 stage of the audit (inter-VM and IPC fuzzing), in the form the two hostile reviews accepted" WITH "These files contain the P5 inter-VM and IPC fuzzing fixes accepted by both reviewers"
- REPLACE "For those, the `-r43` file is byte-identical to the `-main` file and is checked against the branch R4.3 really builds." WITH "For those repositories, the `-r43` and `-main` files are byte-identical and checked against the R4.3 build branch."
- REPLACE "nothing: this file (`68031959...`) **is** the self-contained 2-commit rebase on `origin/main` and is **byte-identical** to" WITH "nothing: this standalone 2-commit rebase (`68031959...`) on `origin/main` is byte-identical to"
- REPLACE "on every newly created top-level or nested directory during incoming" WITH "for each new top-level or nested directory in incoming"
- REPLACE "adds `free(path_dup);` while leaving `close(safe_dirfd)` unchanged" WITH "adds `free(path_dup);`"
- DELETE "; leak detection stayed on throughout"
- REPLACE "repository test suite, the `./run-tests` command under `xvfb-run`" WITH "repository tests: `./run-tests` under `xvfb-run`"
- REPLACE "**identical: no test changed its result**" WITH "**identical results**"
- REPLACE "P5-03 policy cases (11 policy cases):" WITH "P5-03 (11 policy cases):"
- DELETE "About the test suite: "
- REPLACE "Standalone, as verify-fable-p5 asked." WITH "Standalone per verify-fable-p5."
- REPLACE "Left out on purpose, because `verify-fable-p5` rejected them or they are not needed once those are out:" WITH "Omitted because `verify-fable-p5` rejected them or made them unnecessary:"
- REPLACE "available to check how browsers react to `0x12`." WITH "available to test `0x12`."
- DELETE " This patch adds none."
- REPLACE "It needs a non-default setting (`allow_keygen = yes`), and even then the existing" WITH "It requires `allow_keygen = yes` (off by default). Even then the existing"
- REPLACE "**`mypy --strict` (fixed on 5 December 2026, in the `s6` prerequisite).**" WITH "**`mypy --strict` in the `s6` prerequisite.**"
- REPLACE "Qubes ships Linux builds only, where this code is not compiled." WITH "Qubes ships only Linux builds, which exclude this code."
- REPLACE "The `--all-features` flag matters: plain `cargo test` does not build `rpmcanon` at all, as both reviewers" WITH "Plain `cargo test` skips `rpmcanon` without `--all-features`, as both reviewers"
- REPLACE "left the USB device still attached with" WITH "left the USB device attached with"
- REPLACE "Results (scripts run under `dash` and under `bash`, absolute paths redirected into a scratch directory):" WITH "Results (`dash` and `bash`, absolute paths redirected to a scratch directory):"
- REPLACE "Package freshness of a live Qubes system was not checked in this stage (no dom0 access was used)." WITH "This stage used no dom0 access and did not check live Qubes package freshness."

### Reader

1. This is a collection of Qubes userspace patches covering USB attachment and detachment, file transfers, qrexec policy and several helper tools. The README explains which patches to apply, their prerequisites and what the tests established. Neither reviewer found a bug that met the Qubes security bulletin criteria.

2. Users can get a successful USB detach result while the device remains attached, or a successful attach result when no device was attached. Recipients of file transfers can lose up to 16 KiB of memory per directory created by the sender. Stale disposable template rules can break qrexec policy evaluation, and the policy layer can approve an invalid default template that `qubesd` subsequently rejects.

3. The patches preserve USB status errors, reject empty bus IDs, free directory path allocations and handle missing or invalid disposable templates in policy evaluation. They also fix UTF-8 handling, disk validation, U2F protocol errors, duplicate GPG options, build failures and input capability checks.

4. The USB fix captures the original command's exit status before shell negation discards it. The U2F fix preserves slow user touches because both proposed timeout changes lost valid responses in testing. Several other changes were omitted because existing checks already handled the cases or the proposed behavior couldn't be tested.

5. I'd ask for clarification on five points before merging:
   - The introduction says eight repositories, but I count seven in the application table and detailed sections. Which is missing?
   - Why does the application section report `14/14 OK` and the checksum section `15/15 OK`?
   - Which patches were replayed after the December 9 USB rebase? The general application check is dated December 5.
   - Does “`main` already correct” mean upstream `main` or `main` with the prerequisite patches applied?
   - Has anyone confirmed the USB behavior on a live Qubes system and the U2F behavior with a physical key? The documented tests don't establish either.

6. I would have skimmed these sentences:

   > Every commit is authored `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` and keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.

   > The P5 files used a placeholder identity, and `verify-fable-p5` asked for one identity.

   > Commits 1/3 and 2/3 are otherwise the carbon content (tree-identical on `main`), split by concern.

   > Content is identical to the verify-carbon-p5 files (tree-identical on both branches), split by concern; the log message quotes (`'%s'`) that P5 had removed are kept.

   > Standalone per verify-fable-p5.

   > Initial runs reported one `mypy --strict` error before and after this commit in `splitgpg2/test_hardening.py:166` (`Missing type arguments for generic type "dict"`), added by the prerequisite.

   > On 5 December 2026, [`../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch`](../../saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch) (`3e5b5003...`) was updated in place with `typing.Dict[bytes, typing.Union[KeyInfo, SubKeyInfo]]`, so `mypy --strict splitgpg2` reports `0` issues as on plain upstream `main`.

   > Tree-identical to the verify-carbon-p5 file, split by concern.

7. Yes. I'd want to see which failures were reproduced, which normal operations still worked and where simulated tests limited the conclusions. There is no collapsed “Testing and verification” section in the rendered text. The results are already visible throughout the page, and the most useful statement of their limitations comes near the end.

## patches__verified__post-saturation__p6-qubesd-net-whonix__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-1/cut-patches__verified__post-saturation__p6-qubesd-net-whonix__README.md` (24 cuts applied, 0 not found in the text).

### Cuts

- DELETE "These six patch files make network settings take effect when you expect them to."
- REPLACE "All of it sits outside the Qubes security bulletin bar, in" WITH "None meets the Qubes security bulletin criteria. See"
- REPLACE "Both completed placement reviews after Trace 41 keep the preloaded-disposable item, `P6-2`, in folder `02`." WITH "Both placement reviews after Trace 41 keep `P6-2` in folder `02`."
- REPLACE "What it fixes, and the base it applies to" WITH "Fix and base"
- REPLACE "The same 2 commits, based on `release4.3`." WITH "The same 2 commits."
- REPLACE "They commute in either order with" WITH "They apply in either order with"
- REPLACE "What was dropped from the series" WITH "Dropped changes"
- REPLACE "Upstream confirmed that `devices_denied` is an intentional protection of manual attachment in the UI" WITH "Upstream confirmed that `devices_denied` deliberately protects manual attachment in the UI"
- REPLACE "pointed the DNS of a VPN qube back at the clearnet ISP resolver" WITH "sent the VPN qube's DNS back to the clearnet ISP resolver"
- REPLACE "The real `systemd-socket-proxyd` splits on the last colon without stripping `[` / `]`." WITH "`systemd-socket-proxyd` splits on the last colon without stripping brackets."
- REPLACE "To apply it to stock 4.3.53, one `firewall.py` hunk was left out: the one for `_on_expire_timer()`, which only the `11319` fix adds." WITH "The stock 4.3.53 test omitted one `firewall.py` hunk for `_on_expire_timer()`, which only `11319` adds."
- REPLACE "All three requests after the fix were cold starts (about 41–43 s), so the trace doesn't show that a waiting disposable of an unchanged template is still handed out after the fix; that is shown in unit runs only." WITH "All three requests after the fix were cold starts (about 41–43 s). Only unit tests showed that an unchanged template still supplies a waiting disposable."
- REPLACE "A unit run of the placement review (not live) showed what happens on stock 4.3.53 with commit 1 alone:" WITH "The placement review's unit test (not live) showed that on stock 4.3.53 with commit 1 alone,"
- REPLACE "after a temporary rule on the template has expired, every newly preloaded disposable is judged outdated at once" WITH "once a temporary template rule expires, every newly preloaded disposable is immediately judged outdated"
- REPLACE "One edge case remains: a rule that has already expired when it is saved." WITH "One case remains: saving an already expired rule."
- REPLACE "Rebases after upstream moved (6 to 8 December 2026)" WITH "Rebases (6 to 8 December 2026)"
- REPLACE "On 7 December 2026 the file was refreshed once more for the lint-cleaned `11319`." WITH "On 7 December 2026 the file was refreshed for the lint-cleaned `11319`."
- REPLACE "The final tree of the stack is `0ddb0d11bf59`." WITH "Stack tree: `0ddb0d11bf59`."
- REPLACE "What each commit does, in detail" WITH "Commit details"
- DELETE "**No `qubesvm.py` / `cancel_start()` changes.**"
- DELETE " (**zero `qubes-nmhook` changes**)"
- DELETE "The `r43` file has the same 2 commits, based on `release4.3`."
- REPLACE "`P6-6`, split into 4 single-concern commits:" WITH "`P6-6`:"
- REPLACE "`P6-7`, split into 3 single-concern commits:" WITH "`P6-7`:"

### Reader

1. This is an index of six patch files covering disposable qube policy, `qubesd` startup, networking and Whonix. It explains which branches they apply to, what was tested, what went upstream and why some proposed changes were dropped.

2. Users of preloaded disposables can get a qube with outdated firewall rules or tags. Qubes with IPv6 disabled never load the corresponding firewall rules. NetVM and VPN users can have an existing DNS flow continue to the previous resolver. Workstations sharing `sys-whonix` with certain optional profiles can see each other's onion-service events. The non-default `timesync-fail-closed` mode also permits a Tor bypass over loopback. The user-visible consequences of the `qubesd` startup and removal bugs are not stated.

3. The patches reject outdated preloaded disposables, fix startup cleanup and removal and import handling, load the missing IPv6 rules, and correct DNS routing after resolver changes. They also tighten `onion-grater` filtering and Whonix firewall handling. The README says which problems the networking patches address but gives little detail about how they fix them.

4. The text explains why the disposable fix needs the earlier firewall expiry patches and why several proposed changes were dropped. In particular, rerunning DNS setup when a VPN tunnel went down could send DNS to the ISP. The rationale for the other retained implementations is mostly not stated.

5. I'd check the exact published disposable patch stack on a live system. Does an unchanged template still supply a preloaded disposable, and what happens when someone saves an already expired rule? I'd also want to see the DNS test with a WireGuard disconnect, the IPv6 rules actually loaded, and the Whonix tests for the affected configurations. I'd check whether the missing RPM file entry breaks the package build.

6. I skimmed these sentences:

   - “Both placement reviews after Trace 41 keep `P6-2` in folder `02`.”
   - “Every commit keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.”
   - “Upstream `qubes-core-admin` `main` moved to `da440b65e2`, which contains pull request `#992` (merged as `99478535f5`; it moved the call that writes a qube's xenstore entries) and pull request `#979` (it removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`).”
   - “With the rebased `11317c`, `11318` and `11319` files, the unchanged `11317a` and `s5b`, and `pass2-unified/qubes-core-admin-main.patch`, the stack applies cleanly onto `da440b65e2`.”
   - “Round 3 of the P7 review passed this file, with no new unit-test failure at any of the 17 commits.”
   - “On 7 December 2026 the file was refreshed for the lint-cleaned `11319`.”
   - “Only two context blocks in `qubes/firewall.py` changed, with no code change, and it passed again (round 4 of that review, and Round 6 of the cross-signoff).”
   - “Stack tree: `0ddb0d11bf59`.”
   - “The earlier bases were `da440b65e2` and `afb19463`.”

7. Yes, if it existed. The only collapsed sections are “Commit details” and “Review records.” I'd look for testing evidence because the live disposable test used a modified patch, the published stack has only unit-test coverage, and the visible text gives no comparable before-and-after results for the networking or Whonix fixes.

## patches__verified__post-saturation__pass2-unified__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-1/cut-patches__verified__post-saturation__pass2-unified__README.md` (21 cuts applied, 0 not found in the text).

### Cuts

- DELETE "They cover `qubes-core-admin`, `qubes-core-agent-linux`, `qubes-core-admin-linux`, `qubes-core-admin-addon-whonix`, `qubes-core-libvirt`, `qubes-mgmt-salt-dom0-update`, `qubes-app-linux-gpg-sign` and `qubes-core-qubesdb`."
- REPLACE "None of them is a Qubes security bulletin issue, and most were not sent upstream: the record of unsent patches and the advisories give the reason for each ([Where they were sent](#where-they-were-sent))." WITH "None qualifies for a Qubes security bulletin. Most were [not sent upstream](#where-they-were-sent)."
- REPLACE "All of this is build, unit-test and static-check evidence, not a live test." WITH "Verification covered builds, unit tests and static checks, not live tests."
- REPLACE "What it does, how it was verified, and its base" WITH "Changes, verification and base"
- REPLACE "The non-overlapping Pass-2 commits 1/4" WITH "Commit 1/4"
- REPLACE "Commits 2/4 and 4/4 are left out, superseded by `P6-2` and `11317a`." WITH "`P6-2` and `11317a` supersede the omitted commits 2/4 and 4/4."
- REPLACE "The non-overlapping Pass-2 commits `01–10`, `12` and `13`:" WITH "Commits `01–10`, `12` and `13`:"
- REPLACE "commit `11/13` is left out, superseded by `P6-4`." WITH "`P6-4` supersedes the omitted commit `11/13`."
- REPLACE "The `release4.3` backport of the 4-commit series;" WITH "The 4-commit `release4.3` backport;"
- REPLACE "Rebuilt after the round-1 review, so that each of the 4 commits, not just the last one, passes upstream's lint and its own tests, and so that the message of commit 3/4 no longer names `active_template`, which does not exist on `release4.3`." WITH "After the round-1 review, all 4 commits pass upstream's lint and their own tests. Commit 3/4's message no longer names `active_template`, which is absent on `release4.3`."
- REPLACE "Corrected after the round-1 review: the first version changed Qubes patch 0009 to use `attrBuf`, which exists only in libvirt 12.8.0, and did not compile on 10.5.0. That change was removed, and the file now builds the real libvirt 10.5.0 with all 19 Qubes patches at both commits with `-Dwerror=true`." WITH "The first version failed to compile on 10.5.0. After the round-1 review, removing the `attrBuf` change let both commits build libvirt 10.5.0 with all 19 Qubes patches and `-Dwerror=true`."
- REPLACE "Non-overlapping Pass-2 commits: a guard for `RM` with an empty path (`Q1`) and a framing guard for `OK` replies that carry data (`Q2`)." WITH "Guards against `RM` with an empty path (`Q1`) and framing errors in `OK` replies carrying data (`Q2`)."
- REPLACE "The same lines as the `main` file, split into the same 4 commits;" WITH "The same changes and 4-commit split as `main`;"
- REPLACE "The `release4.3` head has been `v4.3.4` since 8 December 2026, and this file no longer applies there.." WITH "This file no longer applies to `release4.3` (`v4.3.4` since 8 December 2026)."
- REPLACE "The key of an empty-key removal sits in a message header on the stack, not on the heap, so the read lands on a type byte; the reproducer's sanitizer report came from calling the function directly with a heap string." WITH "For an empty key, the daemon reads a type byte in the stack-allocated message header. The sanitizer report came from calling the function directly with a heap string."
- REPLACE "And the daemon rejects watch and unwatch commands that come from a qube, so extra bytes after an `OK` reply only confuse the qube's own stream." WITH "The daemon rejects watch and unwatch commands from qubes, so extra bytes after an `OK` reply affect only the qube's own stream."
- REPLACE "They stay on disk so links keep working." WITH "They remain for existing links."
- DELETE "Do **not** apply `11322-01` first: the rebased s6 file already contains that change."
- REPLACE "No unit test fails at any of its 17 commits that doesn't also fail on unpatched upstream." WITH "None of the 17 commits adds a unit-test failure over unpatched upstream."
- DELETE "This folder's file applies unchanged there."
- REPLACE "On `a2ff2c3b28` they still apply (apply-only check, tree `ad500bfe8ab0`; not built or reviewed there)." WITH "On `a2ff2c3b28` they apply (tree `ad500bfe8ab0`); no build or review was run there."

### Reader

1. This is an index of 15 second-pass security and reliability patch files for Qubes OS. It explains which versions they apply to, how they fit with the other patch series, what was tested and which fixes went upstream.

2. The problems vary by component. For example, users restarting `qubes-firewall` risk an IP leak, and a failed `qvm-run` can go unnoticed during a dom0 update. Some entries describe hardening against administrator mistakes, and the two suspected QubesDB problems were later ruled out as daemon vulnerabilities.

3. The series collects fixes that don't overlap with the other patch sets and provides backports where applicable. The README identifies prerequisites, superseded patches, verification results and upstream submission status.

4. Keeping the series separate lets readers apply it alongside the existing patches without duplicating fixes. Separate backports account for differences between branches and dependency versions.

5. I'd check which base and patch order to use for each repository today. The opening claim about `origin/HEAD` is hard to reconcile with the obsolete QubesDB backport and the later rebase history. I'd also check whether the missing RPM entry was resolved by the packaging changes described immediately afterward, and why the firewall patch is called live-tested when the introduction excludes live tests.

6. I skimmed these sentences:

   - “Every commit keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.”
   - “After the round-1 review, all 4 commits pass upstream's lint and their own tests.”
   - “Commit 3/4's message no longer names `active_template`, which is absent on `release4.3`.”
   - “The first version failed to compile on 10.5.0.”
   - “Its tree is `965390ac32aa`.”
   - “A non-blocking review note: the message of `s6` commit 2/2 writes `sanitize_hdr()` instead of `verify_hdr()`, as on `main`.”
   - “It stayed the head until pull request `#929` was merged on 7 December, 13:18 UTC by commit time.”
   - “It contains pull request `#992` (merged as `99478535f5`; it moved the call that writes the xenstore entries) and pull request `#979` ("Drop dead helpers"; it removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`).”
   - “These four files, `s5b` and this folder's `qubes-core-admin-main.patch` were replaced together on 7 December 2026 by versions cleaned up for upstream's `pylint` and `black -l80` jobs; in this folder's file only hunk line numbers and `index` lines changed.”
   - “`main` moved to `062c87ba0d` (7 December 02:03 UTC) and then to `a2ff2c3b28` (pull request `#237`, 13:06 UTC).”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I'd open “Review records” to see whether it establishes which patch versions were actually tested, particularly where the rebase history describes newer revisions.
