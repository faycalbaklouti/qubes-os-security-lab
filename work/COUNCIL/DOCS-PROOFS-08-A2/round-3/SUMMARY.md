# Council DOCS-PROOFS-08-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 34 cuts applied, 1 not found | - | - | 90 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 72 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-08-A2/round-3/cut-docs.patch` (34 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The patch 01 code builds with `-Wall -Wextra -Werror` for both backends, `BACKEND_VMM=xen` and the socket backend." WITH "Patch 01 builds with `-Wall -Wextra -Werror` for both `BACKEND_VMM=xen` and the socket backend."
- REPLACE "Before the qrexec build, the harness builds libvchan-xen from its commit `6a629c8` with one patch applied," WITH "Before building qrexec, the harness builds libvchan-xen at `6a629c8` with one patch,"
- DELETE "Script: `live-bare-metal.sh`, versions: `bare-metal-env.txt`."
- REPLACE "The unit tests compare qubes-app-linux-usb-proxy `main` at 4591e95c with the fix available then." WITH "The unit tests compare qubes-app-linux-usb-proxy `main` at 4591e95c with the then-current fix."
- REPLACE "The source of the tests is not published." WITH "The test source is unpublished."
- REPLACE "Upstream gives a new suffix `C` slot 0 although slots 0 and 1 are taken, and v1 and v2 give it slot 2." WITH "With slots 0 and 1 taken, upstream assigns suffix `C` to slot 0. Both versions assign it to slot 2."
- REPLACE "The base run shows only that the check is missing. Running the issue's steps showed how the base handles such a backup." WITH "The base run shows only that the check is missing. The issue's steps showed how the base handles such a backup."
- REPLACE "In the template the repository is disabled by an override, so this applies once a user enables it: dnf lists it as `disabled` (`f5-override-effective.txt`)." WITH "A template override disables the repository (`f5-override-effective.txt`: dnf reports `disabled`). This applies only after a user enables it."
- REPLACE "The harness also checked the ebuild for the `gentoo-minimal` flavour." WITH "The harness also checked the `gentoo-minimal` ebuild."
- REPLACE "The revision of #101 of 16 December quotes the hash and keeps the upstream result for an empty field" WITH "The 16 December revision of #101 quotes the hash and keeps the upstream result for an empty field"
- REPLACE "The unit tests give the same result on upstream and on v1: `1 failed, 116 passed`, with the same failing test," WITH "Upstream and v1 both report `1 failed, 116 passed`. Both fail"
- REPLACE "This page tested two earlier versions of the fix, not the merged commit." WITH "These tests cover two earlier fixes, not the merged commit."
- REPLACE "With the fix, the failed signature check makes the target fail and stops the build. The downloaded RPM is still listed in the cache directory:" WITH "With the fix, the signature failure stops the build. The cache directory still lists the downloaded RPM:"
- REPLACE "The installer checks the signature of the signed 2019 root commit, but it copies the script from `HEAD` into dom0." WITH "The installer verifies the 2019 root commit's signature but copies the script from `HEAD` into dom0."
- REPLACE "The qube name is shortened from the lab name, from `e2e-…` to `test-…`. The script is the one that ran, with that name changed." WITH "The lab name was shortened from `e2e-…` to `test-…` after the run, including in the script that ran."
- REPLACE "Doing the same at install time, or at first boot, would close the gap for new installs." WITH "Running it at install time or first boot would close the gap for new installs."
- REPLACE "the command that made the devices file of case 4." WITH "the command that created the devices file in case 4."
- REPLACE "The table shows the median, with the range of the 5 runs in brackets." WITH "Each value is the median, with the range of the 5 runs in brackets."
- REPLACE "Run 2 (11:06 to 11:10 UTC) has the full-screen captures and the video, and the numbers below are from it." WITH "Run 2 (11:06 to 11:10 UTC) supplied the full-screen captures, video and numbers below."
- REPLACE "An AI agent inspected all PNGs and several video frames visually." WITH "An AI agent visually checked all PNGs and several video frames."
- DELETE "It was not run live here."
- DELETE "For the test qube `e2e-if3.dot` the suggestion was `e2e-if3.dot-clone-1`."
- REPLACE "This folder is the end-to-end record for commit `22379863f46e4d954833424d42fe3b57f62bd2d0`," WITH "The end-to-end test covered commit `22379863f46e4d954833424d42fe3b57f62bd2d0`,"
- REPLACE "The official stock RPM was reinstalled:" WITH "The official RPM was reinstalled:"
- REPLACE "This folder records the end-to-end test of commit `63ea5bd2bb8a142f1cb80309f6cc760f3bb25dfd`," WITH "The end-to-end test covered commit `63ea5bd2bb8a142f1cb80309f6cc760f3bb25dfd`,"
- REPLACE "With the stock package, the terminal shows `ValueError: list.remove(x): x not in list` before the exit." WITH "The stock package prints that error in the terminal before exiting."
- REPLACE "Unselecting it there changes nothing. The window can only enable it." WITH "The window can enable it but can't clear it."
- REPLACE "Written before the run with the commit. Each line was checked in all three runs." WITH "These checks were written before the patched run and used in all three runs."
- REPLACE "The upstream settings tests pass with and without the commits. 291 passed on `main`, and 293 passed with the series of three commits, which adds two tests for another record." WITH "The upstream settings tests passed: 291 on `main` and 293 with the three commits, which add two tests for another record."
- REPLACE "A Salt state run in test mode changed the qube anyway with the stock package." WITH "With the stock package, a Salt dry run changed the qube."
- REPLACE "With the patch, the same three dry runs left the qube as it was." WITH "With the patch, the same three dry runs left the qube unchanged."
- DELETE "Code inspection found it."
- REPLACE "The render test fills in the members of the group and renders both states" WITH "The test supplies the group members and renders both states"
- REPLACE "The change also removes the dom0 answer, which has a use." WITH "Removing the dom0 answer has a cost."

### Reader

1. This rewrites 26 proof READMEs covering Qubes OS bugs and proposed fixes. It explains what each test demonstrated, which version it tested, and whether the corresponding fix was revised, merged or closed.

2. Maintainers reading the old records could mistake an earlier patch's results for evidence about the current fix. For example, the original qrexec container tests passed, but a later live test exposed a regression. The Gentoo harness also incorrectly described the stock firewall as failing open.

3. The rewrite adds dated status updates, before-and-after tables, selected log excerpts, screenshots and links to later tests. It distinguishes container tests from live runs and identifies results that don't apply to current revisions. It changes documentation only.

4. Keeping the original evidence alongside the later findings lets readers see why a passing test didn't settle an issue. It also preserves the record of unsuccessful fixes and incorrect conclusions.

5. I'd check that the new links resolve, especially those into `../../work/`, and that the quoted results match the logs. I'd also ask about three details:
   - The sys-gui-gpu introduction says the change affects two ask lines, but the excerpt shows four changed lines.
   - The device search description now says a bracket or parenthesis triggers the error. Did the test cover closing brackets and parentheses too?
   - The USB proxy summary says two tests failed, but the excerpt shows only one exception and no failure count. Does the linked log establish both failures?

6. I would have skipped these sentences, particularly where they repeat information already given:
   - “The files retain the test run's original contents and scratch paths.”
   - “Only lab host names, addresses and instance IDs would have been replaced.”
   - “The files are unchanged copies from the test run.”
   - “The question was whether a Gentoo NetVM with `USE="networking -network-manager"`, the `gentoo-minimal` flavour, fails open or fails closed.”
   - “So the stock template (current `release4.2` ebuild) fails closed.”
   - “The qubes appear by role here and by names starting with `e2e-qifix` in the logs.”
   - “KSM was off in dom0, and nothing here depends on timing or memory.”
   - “The screensaver and DPMS were left as found.”
   - “At the end DPMS was enabled again.”
   - “This run didn't do that, something else on the machine did.”

7. There is no “Testing and verification” section to open. These pages are themselves the testing records. I'd open the linked logs and later revisions where the original result was disputed or the fix changed.
