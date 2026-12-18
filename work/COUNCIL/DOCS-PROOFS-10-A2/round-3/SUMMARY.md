# Council DOCS-PROOFS-10-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 42 cuts applied, 2 not found | - | - | 94 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 72 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-10-A2/round-3/cut-docs.patch` (42 cuts applied, 2 not found in the text).

### Cuts

- REPLACE "A known limit was reproduced and remains:" WITH "One known limit recurred:"
- REPLACE "This page tested the earlier branch: the PR #16 head `9a658c5` with the fix on top." WITH "This test used the earlier PR #16 head `9a658c5` with the fix on top."
- REPLACE "Evidence tier: live, with a real Whonix gateway and workstations on the real Tor network, under KVM rather than Qubes-Whonix." WITH "The live KVM test used a Whonix gateway and workstations on the real Tor network."
- REPLACE "The test ran on Qubes OS 4.3.2 with Debian packages built from the base and from the PR head." WITH "The test ran on Qubes OS 4.3.2."
- REPLACE "The tests ran the real qubes-whonix IP rewrite script as root against nine edge cases." WITH "The tests ran the qubes-whonix IP rewrite script as root in nine edge cases."
- REPLACE "The log marks this as a change of behaviour, not a security property." WITH "The log calls this a behaviour change, not a security property."
- REPLACE "curl uses the caller's proxy and still sends the credentials of the wrapper to it in a `Proxy-Authorization` header." WITH "curl still sends the wrapper's credentials to the caller's proxy in a `Proxy-Authorization` header."
- REPLACE "The test ran on Qubes OS 4.3.2: a Whonix-Workstation qube sent the packets, and a capture on the downstream `vif` of the gateway counted what arrived." WITH "On Qubes OS 4.3.2, a capture on the gateway's downstream `vif` counted packets from the Whonix-Workstation qube."
- REPLACE "This page tested the patch as first sent, built into a 3:19.5-1 package." WITH "This test used the original patch in a 3:19.5-1 package."
- REPLACE "Three failed restarts per package, on a gateway that is connected to Tor." WITH "Three failed restarts per package on a Tor-connected gateway."
- REPLACE "The `dom0` row and item (a) are not touched by that pull request." WITH "That pull request leaves the `dom0` row and item (a) unresolved."
- REPLACE "The branch now has two commits, one for the fix and one for its tests." WITH "The branch now has two commits: the fix and its tests."
- REPLACE "This log feeds the dom0 fetch script archives that a hostile disposable could send, with real `curl` and `tar` and a simulated disposable." WITH "The test fed the dom0 fetch script hostile archives using real `curl` and `tar` and a simulated disposable."
- REPLACE "Each log line lists the case, expected and actual results, and files written." WITH "Each line lists the case, expected and actual results, and files written."
- REPLACE "Its branch was reworked on 16 Dec, and both the pull request and the issue now link [the test of the reworked branch](../arkenoi__qubes-win-idd-driver__11-r2/README.md)." WITH "The branch was reworked on 16 Dec. Both the PR and the issue link [the revised test record](../arkenoi__qubes-win-idd-driver__11-r2/README.md)."
- REPLACE "The child stands in for a qube created by the management qube. It carries the `created-by-` tag of the management qube, set from dom0." WITH "The child simulates a qube created by the management qube, with its `created-by-` tag set from dom0."
- REPLACE "Each set of files was checked against the same list of expected allow and deny results" WITH "Each file set used the same expected allow and deny results"
- REPLACE "After the patches were mailed, the packages and the template were built with the project's own build steps and tested on bare-metal Qubes OS 4.3.2." WITH "After mailing, the packages and template were built with the project's own tools and tested on bare-metal Qubes OS 4.3.2."
- REPLACE "Only the firewall results of attempt 8 are used. That part finished before its git part failed." WITH "Only the firewall results of attempt 8 are used. The firewall test finished before git failed."
- REPLACE "The live test compared two of the four bugs on qusal main and the first head of ben-grande/qusal#148." WITH "The live test compared qusal main with the first head of ben-grande/qusal#148."
- REPLACE "The test compared qusal main with the 12 Dec PR head on throwaway qubes on bare-metal Qubes OS 4.3.2." WITH "The test compared qusal main with the 12 Dec PR head on bare-metal Qubes OS 4.3.2."
- REPLACE "Nothing was logged in the journal for the filtered events." WITH "The journal showed no filtered events."
- REPLACE "That script is `qubes-keepass-dom0.sh` at `cd22a38`." WITH "The script was `qubes-keepass-dom0.sh` at `cd22a38`."
- REPLACE "i3 is not installed in this dom0, so i3 was not run live." WITH "i3 was not tested live because it wasn't installed in dom0."
- REPLACE "The root group of the database is exposed to the Secret Service, the setting the README asks for." WITH "The database exposes its root group to the Secret Service as the README requires."
- REPLACE "The screen captures are `gm import -window root`, so they show the whole dom0 screen." WITH "`gm import -window root` captured the whole dom0 screen."
- REPLACE "One result changed in the revision: a folder path outside printable ASCII, such as `CLÉ`, now ends the export with an error." WITH "The revision now rejects folder paths outside printable ASCII, such as `CLÉ`, with an export error."
- REPLACE "The test of a USB folder path with a space fails on upstream with `export cancelled` and passes with both versions of the fix, `sdw-v1` and `sdw-v2`." WITH "The USB path test with a space fails upstream with `export cancelled` and passes with both fixes, `sdw-v1` and `sdw-v2`."
- REPLACE "The three failures on both trees are `test_legacy_config_is_migrated` and the two cases of `test_replaces_blank_template_without_asking`." WITH "Both trees fail `test_legacy_config_is_migrated` and the two cases of `test_replaces_blank_template_without_asking`."
- REPLACE "The check is `_jcat_verification()` in `contrib/qubes/src/fwupd_receive_updates.py`." WITH "The check runs in `_jcat_verification()` in `contrib/qubes/src/fwupd_receive_updates.py`."
- REPLACE "The Xen boots showed one detail that user-space sanitizer harnesses do not:" WITH "The Xen boots showed what user-space sanitizers miss:"
- REPLACE "With patch 2 applied, address `0x00000000` is untouched, no partial variables are exported, and GRUB prints the out-of-memory error before it reaches its prompt." WITH "With patch 2, GRUB leaves `0x00000000` untouched, exports no partial variables and prints the out-of-memory error before its prompt."
- REPLACE "Both patches are in [`patches/`](patches/) as `git format-patch` files." WITH "[`patches/`](patches/) contains both `git format-patch` files."
- REPLACE "The commands for each case:" WITH "Commands:"
- REPLACE "The two SIGSEGV core dumps come from an earlier test session in the same boot" WITH "The two SIGSEGV core dumps came from an earlier test in the same boot"
- REPLACE "All ok, and `virtxend` never restarted." WITH "`virtxend` never restarted."
- REPLACE "No live test: the test system has no PCI device with VPD." WITH "No live test: the system has no PCI device with VPD."
- REPLACE "Physical USB hardware and a physical xHCI controller. The USB device is virtual: Gadget Zero on `dummy_hcd` inside KVM guests." WITH "Physical USB hardware and xHCI controllers. The tests used Gadget Zero on `dummy_hcd` inside KVM guests."
- REPLACE "Its tests are in the [v3 proof](../linux__usbip__vhci-iso-in-replies-v3/README.md), and" WITH "The [v3 proof](../linux__usbip__vhci-iso-in-replies-v3/README.md) records its tests, and"
- REPLACE "Our 2/4 should not be applied, and it was withdrawn on linux-usb on 14 Dec 2026, in a reply to his v3." WITH "Our 2/4 should not be applied. It was withdrawn on linux-usb on 14 Dec 2026 in the reply to his v3."
- REPLACE "The host was a bare-metal Qubes OS 4.3.2 system with Xen 4.19.6" WITH "The host ran Qubes OS 4.3.2 on bare metal with Xen 4.19.6"
- REPLACE "A frontend guest can put a kernel WARNING into the log of the backend guest through one xen-blkback bug, which is a crash with `panic_on_warn`." WITH "One xen-blkback bug lets a frontend guest trigger a kernel WARNING in the backend guest, crashing it with `panic_on_warn`."

### Reader

1. This revises 26 proof pages covering Qubes OS and related projects. It explains what each test established, which revision it tested, and where to find later results, corrections or withdrawn patches.

2. Maintainers and users following an older proof link could mistake a test of an earlier patch for evidence about the current revision. For example, the first SecureDrop fix exported to a drive labelled `CLÉ`, while the revised fix rejects that label.

3. The change puts the findings and before-and-after results near the top of each page, identifies the tested revisions, links subsequent tests and spells out what the tests did not cover. It also records upstream decisions and who wrote and reviewed the documentation.

4. Keeping the original test records alongside links to later revisions preserves the evidence behind earlier reports. Readers can see which conclusions still hold without confusing a simulated test with a live run or a withdrawn fix with the proposed solution.

5. I would check that the revision links resolve, the result tables agree with the original logs, and the stated upstream decisions match the correspondence. I would also ask about three passages:
   - Advisory 20 says no RemoteVM means “nothing here applies.” Does that refer only to H02-01? The disposable policy findings appear independent of RemoteVM.
   - The disposable fetch record describes 39 checks and says the log starts with 25 passing checks. Are those 25 additional checks or part of the 39?
   - The GRUB opening describes allocation failures without mentioning until much later that the test injected them. Could that qualification appear with the result?

6. I would skim these sentences, particularly after encountering them on several pages:

   - “Only host names, addresses and instance IDs would be replaced for publication.”
   - “Nothing here depends on timing or memory accounting.”
   - “KSM was off in dom0, and nothing here depends on timing or memory.”
   - “No claim in the mailed series was contradicted.”
   - “The live KVM test used a Whonix gateway and workstations on the real Tor network.”
   - “The scripts are in `scripts/`.”
   - “The throwaway qubes, template and policy file were removed afterwards.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.”
   - “Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open in this text. The proof pages already show the results, setup and limitations. I would follow the linked revision records and raw logs when checking a particular claim.
