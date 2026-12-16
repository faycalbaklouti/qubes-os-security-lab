# Council RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11-body, round 1 (prose, arkenoi/qubes-win-idd-driver), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11-body/round-1/cut-body.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised management qube controls the qrexec calls it makes, and with the optional testbed policy installed in dom0 it can cross qube isolation: it can open a shell in a qube the testbed is not meant to reach, and the window screenshot service can hand it a dom0 window." WITH "A compromised management qube controls its qrexec calls. With the optional testbed policy installed in dom0, it can open a shell outside the testbed and obtain a screenshot of a dom0 window."
- REPLACE "I showed both on bare-metal Qubes OS 4.3.2 with `main`: the management qube tagged an unrelated qube `win-idd-testbed` and opened a shell in it, and `local.WinWindowShot` returned it a PNG of a dom0 window." WITH "On `main`, the management qube tagged an unrelated qube `win-idd-testbed` and opened a shell in it. `local.WinWindowShot` returned a PNG of a dom0 window."
- REPLACE "This needs the policy from `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy`, and for the screenshot part `dom0/15-install-window-screenshot-service.sh`." WITH "Either `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy` is required. Screenshots also require `dom0/15-install-window-screenshot-service.sh`."
- REPLACE "Every grant they make on other qubes is keyed on a tag, so tagging any qube extends all of them to it, `qubes.VMShell` included." WITH "All grants on other qubes depend on tags, so tagging a qube extends every grant to it, including `qubes.VMShell`."
- REPLACE "Separately, when no window has `_QUBES_VMNAME` equal to the requested qube, the screenshot service falls back to the windows without that property whose title contains the qube's name." WITH "If no window matches the requested qube by `_QUBES_VMNAME`, the service searches windows without that property for the qube's name in their titles."
- DELETE "The first commit scopes the tag rules like the grants around them."
- REPLACE "Qubes OS gives every qube the dev qube creates the tag `created-by-<dev-qube>`, and only dom0 can set or remove it." WITH "Only dom0 can set or remove the `created-by-<dev-qube>` tag assigned to each qube the dev qube creates."
- REPLACE "Tag names stay open, so a new test qube still joins the testbed without a dom0 visit, and `quick-upgrade.sh` can still tag its subject `win-idd-subject`." WITH "Unrestricted tag names let new test qubes join without dom0 intervention and let `quick-upgrade.sh` tag its subject `win-idd-subject`."
- REPLACE "The second commit removes the title fallback from dom0/15. Windows are selected by `_QUBES_VMNAME` only." WITH "dom0/15 now selects windows by `_QUBES_VMNAME` alone."
- REPLACE "The fallback was meant for a guest without a GUI agent, but such a guest's display is the stubdomain window, which carries `_QUBES_VMNAME`, so it is still captured." WITH "Guests without a GUI agent use the stubdomain window, so they need no title fallback."
- REPLACE "What remains: the management qube can still set any other tag on the qubes these rules cover, so a policy elsewhere that trusts such a tag would reach those qubes." WITH "The management qube can still set arbitrary tags on those qubes, extending any other policy that trusts those tags to them."
- REPLACE "`local.WinFullScreen` (dom0/07) is not changed; it returns the whole screen by design." WITH "`local.WinFullScreen` (dom0/07) still returns the whole screen by design."
- REPLACE "I ran the same driver script on a bare-metal Qubes OS 4.3.2 machine against `main`, this branch, and this branch with both commits reverted, with every call made by real qrexec from a throwaway management qube." WITH "I ran the same script on bare-metal Qubes OS 4.3.2 against `main`, this branch and this branch with both commits reverted. All calls used real qrexec from a throwaway management qube."
- REPLACE "I did not test with a Windows guest or the win-idd driver, since the change is dom0 policy and a dom0 service; the offline suites pass the same 100 and fail the same 4 as on `main` (no `pwsh` on the test machine)." WITH "I did not test a Windows guest or the win-idd driver because only dom0 policy and a dom0 service change. The same 100 offline tests pass and the same 4 fail as on `main` (no `pwsh`)."

### Reader

1. The optional Windows IDD testbed policies give a compromised management qube access to qubes outside the testbed. The screenshot service can also return a dom0 window instead of the requested guest window. This PR restricts tag changes and removes the screenshot service’s window-title fallback.

2. Users who installed either testbed policy risk a compromised management qube opening a shell in an unrelated qube. Users who also installed the screenshot service risk exposing a dom0 window whose title contains a halted testbed qube’s name. The packaged RPM alone is unaffected.

3. The change removes the broad tag permissions from `mgmt/10`, restricts tag operations in `dom0/12` based on qube ownership and testbed membership, and makes `dom0/15` select windows solely by `_QUBES_VMNAME`.

4. The creator tag lets the management qube configure its own test qubes without granting it control over unrelated ones. Allowing arbitrary tag names preserves existing automation. The screenshot fallback is unnecessary because qubes-guid sets `_QUBES_VMNAME` even on stubdomain windows.

5. I’d check whether both policy variants still support the normal testbed setup and upgrade workflow. I’d also want to understand which other policies trust tags the management qube can still assign, and whether the same management qube has access to `local.WinFullScreen`. That affects what confidentiality guarantee the screenshot fix provides.

6. I would have skimmed these sentences:
   - “A compromised management qube controls its qrexec calls.”
   - “On `main`, the management qube tagged an unrelated qube `win-idd-testbed` and opened a shell in it.”
   - “`local.WinWindowShot` returned a PNG of a dom0 window.”
   - “Written with AI assistance: AI models found both bugs, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. The visible text establishes that the unwanted operations were refused. I’d open the section to see whether legitimate tag changes, upgrades and screenshots still worked, particularly for Windows guests without a GUI agent.
