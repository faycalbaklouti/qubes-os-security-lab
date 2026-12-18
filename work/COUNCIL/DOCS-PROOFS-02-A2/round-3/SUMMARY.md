# Council DOCS-PROOFS-02-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut council-r3-docs.patch: openai/gpt-6.3-astra | 42 cuts applied, 0 not found | - | - | 117 s |
| reader council-r3-docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 84 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## council-r3-docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-02-A2/round-3/cut-council-r3-docs.patch` (42 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each request came from the client qube. The stock server ran `main`, and the other ran the PR." WITH "The client qube sent each request to both servers, `main` and the PR."
- DELETE "One option is enough for a Split GPG client to make the backend trust a key ultimately, for every client of that backend."
- REPLACE "The last row set `SOPS_GPG_EXEC=qubes-gpg-client`. It means that sops can't use `qubes-gpg-client` directly with any version, so the patch's change of behaviour for direct callers does not affect sops." WITH "The last row used `SOPS_GPG_EXEC=qubes-gpg-client`. Direct calls fail with all three builds, so the change for direct callers doesn't affect sops."
- REPLACE "### A test setup note on `.ssh-add-option` files" WITH "### `.ssh-add-option` files in the test"
- REPLACE "[`logs/earlier-runs/`](logs/earlier-runs/) keeps runs that later runs replaced." WITH "[`logs/earlier-runs/`](logs/earlier-runs/) contains superseded runs."
- DELETE "The Results section below shows it on Qubes OS 4.3.2 with the shipped 1.1.0."
- REPLACE "There were 0 AVC denials of any kind that boot." WITH "That boot had 0 AVC denials."
- REPLACE "The code that this page tested is no longer upstream." WITH "The tested code is no longer upstream."
- REPLACE "The backend and frontend qubes are named by role here, and their names begin with `e2e-` in the logs." WITH "The qubes appear by role here and by names starting with `e2e-` in the logs."
- REPLACE "The USB device is a mass-storage device that the kernel's `dummy_hcd` and a configfs gadget (`usb_f_mass_storage`) create in the backend." WITH "The kernel's `dummy_hcd` and a configfs gadget (`usb_f_mass_storage`) create the mass-storage device in the backend."
- REPLACE "This happens for example with devices that attach automatically when the qube starts." WITH "This can happen during automatic attachment at qube startup."
- REPLACE "With the patch, which locks the port choice and the attach, no attach failed in these runs." WITH "The patch locks port selection and attachment. No attach failed in these runs."
- REPLACE "The failures come from a race, so their counts depend on timing, which KSM can change." WITH "KSM can change the timing of the race and thus the failure counts."
- REPLACE "`rpm -qa` and the checksums of `/etc/pam.d` were identical to the state before the test. The end of the log shows it." WITH "The end of the log shows that `rpm -qa` and the `/etc/pam.d` checksums matched their pre-test values."
- REPLACE "[`setup-attempts/`](setup-attempts/) keeps two earlier runs that had mistakes in the test setup." WITH "[`setup-attempts/`](setup-attempts/) contains two runs with setup errors."
- REPLACE "The cases that let a login through without a token gave the same result as in the final run." WITH "Logins without a token succeeded in the same cases as in the final run."
- REPLACE "There, `pacman -Sy` returned 0, and so did an install of `tree` from the Arch repositories. A download of `qubes-vm-core` from the Qubes repository also returned 0." WITH "`pacman -Sy` and the install of `tree` from the Arch repositories both returned 0. Downloading `qubes-vm-core` from the Qubes repository also returned 0."
- REPLACE "This page tested an earlier head of the pull request, `5c2610a7`." WITH "The tested PR head was `5c2610a7`."
- REPLACE "The key that the PR's file imports is `EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796`." WITH "The PR's file imports `EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796`."
- REPLACE "The component that was built, signed and published is `example-advanced` for `host-fc41`." WITH "The test built, signed and published `example-advanced` for `host-fc41`."
- REPLACE "The installer build's template cache step accepted a template RPM without any signature, and one signed with the Fedora key." WITH "The installer cached an unsigned template RPM and one signed with the Fedora key."
- REPLACE "It used a real disposable, real qrexec and the real `qfile-unpacker`." WITH "It used a real disposable, qrexec and `qfile-unpacker`."
- REPLACE "A later run of all the CI's pytest targets in `qubesos-ci:latest` also ran those 11 tests." WITH "A later run of all CI pytest targets in `qubesos-ci:latest` included those 11 tests."
- REPLACE "It was also the same with git 2.54.0 in a Fedora 42 container with builderv2's Python dependencies" WITH "It also held with git 2.54.0 in a Fedora 42 container with builderv2's Python dependencies"
- REPLACE "The checks used the real `PublishPlugin` subclasses with stubbed GPG and metadata signing commands." WITH "The checks stubbed GPG and metadata signing in the real `PublishPlugin` subclasses."
- REPLACE "The dom0 timezone was set to `America/New_York` for the test." WITH "The test set dom0's timezone to `America/New_York`."
- REPLACE "Both test RPMs carry the add-on code of the shipped release 4.3.7, without and with the PR's change. The installed file hashes below show it." WITH "The installed file hashes below show that both RPMs used the shipped 4.3.7 add-on, without and with the PR's change."
- REPLACE "A fresh installation of a Whonix template with `qvm-template install` was not repeated during the run." WITH "This run didn't repeat a fresh Whonix template installation with `qvm-template install`."
- DELETE "A second start and stop with a new ID."
- REPLACE "The test files `tests/events.py` and `tests/app.py` pass. Together they give `80 passed`, and pylint gives `10.00/10`." WITH "`tests/events.py` and `tests/app.py` together give `80 passed`. Pylint gives `10.00/10`."
- DELETE "A clean shutdown still cleans up."
- REPLACE "The audio process `pacat-simple-vchan` was alive, as PID `17137`, and held its lock." WITH "`pacat-simple-vchan` was running as PID `17137` and held its lock."
- REPLACE "In the scripted runs, the `qvm-run` right after `qvm-start` came too early, before qrexec was up. So the boot check was repeated by hand after the run." WITH "The script called `qvm-run` after `qvm-start` but before qrexec was ready, so the boot check was repeated by hand afterwards."
- REPLACE "In each arm the real dom0 tools were restarted on the new library. These are `qui-domains`, through its widget wrapper, and `qvm-start-daemon --all --watch`, both as the desktop user." WITH "Each run restarted `qui-domains` through its widget wrapper and `qvm-start-daemon --all --watch` as the desktop user on the new library."
- REPLACE "The evidence tier is a live run on bare metal, with the whole `main` stack." WITH "The full `main` stack ran on bare metal."
- REPLACE "The PR describes a comparison of skip decisions before and after the change in the qubesos-ci image. That covered 64 cases, with four values for each of the three variables:" WITH "The PR reports 64 before-and-after comparisons of skip decisions in the qubesos-ci image, with four values for each of three variables:"
- REPLACE "In these commands, the names of the test qubes begin with `e2e-`." WITH "Test qube names in these commands start with `e2e-`."
- REPLACE "In the second, a qubesd restart by another test at the same time broke the stock half." WITH "In the second, another test restarted qubesd and broke the stock run."
- REPLACE "The truncated restores leave the same result behind with every version." WITH "Every version leaves the same truncated restore result."
- REPLACE "The commit makes the restore report it, and it doesn't change what gets written." WITH "The commit changes error reporting, not the restored contents."
- REPLACE "That case did not come up in this run. It is there so that a failing volume import is handled the same way as the dom0-home one." WITH "This run didn't cover that case. The check handles a failed volume import like a failed dom0-home import."
- REPLACE "PR #545 + this commit gave the same 1 error, the same 3 errors and the same pylint result." WITH "PR #545 + this commit gave the same results: 1 error, 3 errors with slow tests, and the same pylint score and warnings."

### Reader

1. This rewrites 26 proof READMEs covering Qubes OS security findings, bugs and performance improvements. Each page explains what happened in the tests, which version was tested and where to find the evidence. Several distinguish the original patch from the version that maintainers eventually merged or revised.

2. Readers checking an issue or pull request can mistake results from an earlier patch for evidence about the current fix. The Whonix record also identified the wrong source versions, and the backup restore record incorrectly listed a case as untested.

3. The change puts the observed behavior and test results first, adds before-and-after tables, links the relevant logs and later revisions, and spells out what wasn't tested. It also corrects factual errors and adds model disclosures.

4. A maintainer can see whether a test answers their question before reading the setup or downloading logs. Keeping the original results separate from later revisions also makes clear which claims the evidence supports. The reason for grouping these 26 pages into one change is not stated.

5. I'd check that the links to revised proofs resolve and that the corrected Whonix package hashes and backup restore claims match the logs. I'd also ask why several pages say the audit sends only security fixes upstream since 14 December. Is that still the policy? On #545, what establishes that the test errors and pylint warnings came from the container? Seeing them on both branches establishes that the patch didn't introduce them.

6. I would have skipped these sentences on a first pass:

   - “Nothing in this test depends on timing or memory accounting.”
   - “This functional test measures no timing or memory.”
   - “This is a functional test with no timing claims.”
   - “These checks measure no timing or memory.”
   - “Nothing here measures timing or memory.”
   - “The throwaway qubes, the template and the policy file were removed after the run.”
   - “All throwaway test qubes were removed.”
   - “All throwaway qubes and files were removed afterwards.”
   - “The job logs were downloaded from gitlab.com.”
   - “The record of the revision tests it.”
   - “The record of the current version tests it.”
   - “The record of that version tests it.”

7. No. There is no “Testing and verification” fold in the supplied text. These pages are themselves the verification records. I'd go straight to the linked logs for any result that affects the merge decision.
