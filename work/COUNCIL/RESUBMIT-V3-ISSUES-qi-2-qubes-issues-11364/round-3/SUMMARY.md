# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Windows qube runs the file received through `qubes.OpenInVM` instead of opening it for viewing or editing." WITH "The Windows qube runs the file sent through `qubes.OpenInVM` instead of opening it to view or edit."
- REPLACE "Reproduced on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11: `payload.bat` sent from a Fedora qube with `qvm-open-in-vm` ran. It wrote the `whoami` output to a marker file and started Calculator." WITH "In the test, `payload.bat` sent from a Fedora qube ran in Windows 11."
- REPLACE "The default policy prompts without showing the file name, but allows `@dispvm` without a prompt." WITH "The default policy prompts without showing the file name, except for `@dispvm`, which it allows silently."
- REPLACE "Executable and script types are refused rather than executed, and accepted files are placed inside their temporary directory." WITH "The service refuses executables and scripts and saves accepted files inside their temporary directory."
- REPLACE "The same service also writes files beside the new temporary directory, leaving it empty." WITH "The service writes files beside the temporary directory, leaving it empty."
- REPLACE "The review there still has to decide how documents keep opening in their usual applications." WITH "How to keep documents opening in their usual applications remains under review."

### Reader

1. A compromised qube can use `qubes.OpenInVM` to run a program or script in a Windows qube with Qubes Windows Tools installed. The Windows service also saves received files beside the temporary directory it creates.

2. Users who approve an open request can unknowingly run commands in their Windows qube because the prompt doesn't show the file name. The default policy also allows requests to `@dispvm` without prompting if the caller uses a Windows disposable template.

3. QubesOS/qubes-core-agent-windows#21 fixes the temporary path and prevents received programs and scripts from running. How to preserve normal document opening remains under review.

4. The Windows shell's `open` action executes programs and scripts. The reason for choosing the particular fix in the PR is not stated.

5. I'd check whether the fix reliably prevents execution while still opening ordinary documents in their usual applications. I'd also check that received files stay inside the temporary directory and are removed afterward.

6. I would have skipped these sentences:
   - “On Linux qubes with Xfce templates, `*.desktop` files sent this way run too (QubesOS/qubes-core-agent-linux#715).”
   - “The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md) has the full log, the full-screen screenshots and the run with the PR.”

7. There is no “Testing and verification” section here. I'd open “Stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube” to check the evidence of execution. Before merging, I'd also follow the proof link for the patched result and normal document handling.
