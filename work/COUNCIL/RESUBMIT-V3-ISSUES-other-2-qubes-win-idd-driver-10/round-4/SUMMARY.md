# Council RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10, round 4 (issue, arkenoi/qubes-win-idd-driver), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10/round-4/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "by sending qrexec calls that the testbed policy allows" WITH "through qrexec calls allowed by the testbed policy"
- REPLACE "It can also get images of dom0 windows whose title contains a testbed qube's name, while that qube has no windows of its own." WITH "It can also capture dom0 windows whose titles contain a testbed qube's name when that qube has no windows."
- REPLACE "Tests on Qubes OS 4.3.2 (main `6fc67415`) showed both: the management qube tagged an unrelated qube, then opened a shell in it." WITH "In tests, the management qube tagged an unrelated qube and opened a shell in it."
- REPLACE "The same policy allows" WITH "It also allows"
- REPLACE "the windows that carry no `_QUBES_VMNAME`, and dom0's own windows never carry one." WITH "windows without `_QUBES_VMNAME`. Dom0 windows never carry one."
- REPLACE "The management qube can then set only the `win-idd-testbed` tag, and only on qubes it created. The PR also removes the title fallback." WITH "It restricts the management qube to setting `win-idd-testbed` on qubes it created and removes the title fallback."

### Reader

1. The optional Windows IDD testbed gives its management qube more access than intended. A compromised management qube can run commands in unrelated qubes and capture certain dom0 windows.

2. Users who installed the optional testbed scripts in dom0 are affected. The management qube can grant itself shell access to unrelated qubes by tagging them. The screenshot service can return a dom0 window whose title contains the target qube’s name when that qube has no mapped windows. Installing the RPM alone doesn't expose either problem.

3. PR #11 limits the management qube to setting the `win-idd-testbed` tag on qubes it created and removes the screenshot service’s title fallback.

4. The management qube shouldn't be able to grant itself access to unrelated qubes. A window title alone doesn't establish which qube owns the window.

5. I'd check how the fix establishes which qubes the management qube created, whether both policy files are fixed, and whether normal testbed setup and screenshots still work. I'd also check what existing installations need to do to pick up the fixes.

6. “Both code paths are unchanged at `57e60883`.”

   “Written with AI assistance: AI models found the bugs, ran the tests in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There’s no “Testing and verification” section in the rendered text. I'd open “Decisive lines from run.log” to check whether it shows both failures and the results after applying the fix.
