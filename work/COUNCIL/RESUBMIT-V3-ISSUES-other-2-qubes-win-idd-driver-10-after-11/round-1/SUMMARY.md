# Council RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10-after-11, round 1 (issue, arkenoi/qubes-win-idd-driver), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 41 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10-after-11/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "by sending qrexec calls that the testbed policy allows" WITH "using qrexec calls the testbed policy allows"
- REPLACE "Only users who installed the optional testbed scripts in dom0 are affected." WITH "This affects only users who installed the optional testbed scripts in dom0."
- REPLACE "Tests on bare-metal Qubes OS 4.3.2 (main `8f8725a5`) showed both: the management qube tagged an unrelated qube and opened a shell in it." WITH "On bare-metal Qubes OS 4.3.2, the management qube tagged an unrelated qube and opened a shell in it."
- REPLACE "The same policy allows `qubes.VMShell` in any qube tagged `win-idd-testbed`." WITH "It also allows `qubes.VMShell` in any qube tagged `win-idd-testbed`."
- REPLACE "Both code paths are unchanged at `f8810d96`." WITH "Both bugs remain at `f8810d96`."
- REPLACE "PR #11 fixes both bugs. It lets the management qube set and remove tags only on the qubes it created, and tag names stay open. It also removes the title fallback." WITH "PR #11 lets the management qube set and remove any tag only on qubes it created. It removes the title fallback."

### Reader

1. This reports two security bugs in the optional Windows IDD testbed. A compromised management qube can gain shell access to unrelated qubes and capture screenshots of dom0 windows.

2. Users who installed the optional testbed scripts in dom0 are affected. The management qube can grant itself shell access by tagging an unrelated qube. When a testbed qube has no mapped windows, the screenshot service can return a dom0 window whose title contains that qube's name. Installing the RPM alone doesn't expose users to either bug.

3. PR #11 restricts tag changes to qubes the management qube created and removes the screenshot service's title fallback.

4. The restrictions prevent the management qube from extending its own access to unrelated qubes and prevent window titles from being mistaken for evidence of window ownership.

5. I'd check how the policy establishes which qubes the management qube created, whether both policy copies are fixed, and whether normal testbed setup and screenshots still work. I'd also want to see both failures reproduced before the fix and prevented afterward.

6. I would have skimmed these sentences:
   - “See [the policy rule](https://github.com/arkenoi/qubes-win-idd-driver/blob/f8810d960c2386947877e16180fdadf8e010443f/dom0/12-install-policy-tagged.sh#L65).”
   - “Both bugs remain at `f8810d96`.”
   - “Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from run.log” to check what the live test demonstrated, particularly whether it covers both bugs after the fix.
