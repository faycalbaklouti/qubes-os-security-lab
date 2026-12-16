# Council RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10, round 3 (prose, arkenoi/qubes-win-idd-driver), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10/round-3/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This only affects users who installed the optional testbed scripts in dom0." WITH "Only users who installed the optional testbed scripts in dom0 are affected."
- REPLACE "Tests on Qubes OS 4.3.2 with main at `6fc67415` showed both. The management qube tagged an unrelated qube, then opened a shell in it." WITH "On Qubes OS 4.3.2 (main `6fc67415`), the management qube tagged an unrelated qube, then opened a shell in it."
- DELETE "There are two bugs:"
- REPLACE "After a qube gets the `win-idd-testbed` tag, the same policy allows `qubes.VMShell` in it." WITH "The same policy allows `qubes.VMShell` in any qube tagged `win-idd-testbed`."
- DELETE "So it returns any dom0 window whose title contains the qube's name."
- REPLACE "To reproduce, install the testbed policy, then run this from `win-idd-mgmt`:" WITH "Install the testbed policy, then run from `win-idd-mgmt`:"
- REPLACE "Until this is fixed, you can delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy." WITH "Until fixed, delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy."
- REPLACE "While the screenshot service is installed, don't keep dom0 windows open whose title names a testbed qube." WITH "While the screenshot service is installed, close dom0 windows whose titles name a testbed qube."
- REPLACE "Full logs are on the [proof page]" WITH "Full logs: [proof page]"

### Reader

1. The optional Windows driver testbed gives its management qube more access than intended. A compromised management qube can open shells in unrelated qubes and capture certain dom0 windows.

2. Users who installed the optional testbed scripts in dom0 are affected. The management qube can grant itself shell access by tagging an unrelated qube. When a testbed qube has no mapped windows, the screenshot service can return a dom0 window whose title contains that qube’s name. Installing the `.noarch.rpm` alone doesn't expose either problem.

3. PR #11 limits the management qube to setting the `win-idd-testbed` tag on qubes it created and removes the screenshot service’s title fallback.

4. The unrestricted tagging rule defeats the shell access restriction. A window title alone doesn't establish which qube owns the window. The proposed changes address both causes.

5. I'd check how the policy establishes which qubes the management qube created, whether both policy variants are fixed, and whether legitimate testbed setup and screenshots still work. I'd also want to see both reproductions fail after the fix.

6. I skimmed these sentences:
   - “See [the policy rule](https://github.com/arkenoi/qubes-win-idd-driver/blob/57e6088338b049487d8e463b53d8596d8496bea3/dom0/12-install-policy-tagged.sh#L65).”
   - “Both code paths are unchanged at `57e60883`.”
   - “Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There’s no “Testing and verification” section here. I'd open “Decisive lines from run.log” to check the observed results, then look at PR #11 for the post-fix and regression tests.
