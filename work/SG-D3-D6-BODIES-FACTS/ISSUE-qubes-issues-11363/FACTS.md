# FACTS: QubesOS/qubes-issues#11363 (issue body rewrite, kind sec:mid, template Bug report)

- Title (unchanged, for context only): qubes.OpenURL starts local programs in Windows qubes with Qubes Windows Tools [sec:mid]
- What the user sees: a qube that asks a Windows qube to open a URL can make it start a local program instead, for example Calculator or `cmd.exe`.
- Security grounds, attacker: a compromised qube that the policy lets call `qubes.OpenURL` on a Windows qube; it controls the bytes of the request.
- Security grounds, boundary: it starts programs in another qube, the Windows qube, where it should only open a web URL.
- Security grounds, precondition: a Windows qube with the optional Qubes Windows Tools; the default policy asks the user first and the `qubes.OpenURL` prompt doesn't show the URL, and it allows `@dispvm` without a prompt, which reaches a Windows qube only when the caller's default disposable template is one; programs start without arguments.
- Security grounds, shown: on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, requests from a Fedora qube that end in a NUL byte started Calculator (two requests) and a `cmd.exe` window (a third).
- On Linux qubes, `qubes.OpenURL` accepts only `http://`, `https://` and `ftp://` URLs.
- Steps (1): Install Qubes Windows Tools 4.3.0 in a Windows qube `win`.
- Steps (2): Allow a qube `work` to call `qubes.OpenURL` on `win` (or approve the prompt).
- Steps (3): In `work` run: `printf 'C:\\Windows\\System32\\calc.exe\0' | qrexec-client-vm win qubes.OpenURL`
- Expected (observation to state): the request is refused because it isn't a web URL, as on Linux qubes.
- Actual (observation): Calculator starts in `win`; `file:///C:/Windows/System32/calc.exe` and `C:\Windows\System32\cmd.exe`, each followed by a NUL byte, do the same.
- Cause pointer (one permalink): the Windows service hands whatever it receives to the Windows shell's "open" action without checking that it is a web URL: https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/open-url/open-url.c#L34-L51
- The request has to end with a NUL byte for the path to be used as is; the PR explains the details.
- Workaround: deny `qubes.OpenURL` to Windows qubes in the policy, for example `qubes.OpenURL * @anyvm win deny` in `/etc/qubes/policy.d/30-user.policy`.
- Affected releases: Qubes OS 4.3 with Qubes Windows Tools 4.3.0-1; `main` (`02d51a1`) and the `release4.3` tag `v4.2.2` have the same `open-url.c`.
- Our open PR with the fix: QubesOS/qubes-core-agent-windows#20 (it carries the explanation and the before and after runs).
- Proof page (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/edd0cfe75e344f59c93dd857b931d0d70ee4e2ff/proofs/QubesOS__qubes-core-agent-windows__20/README.md
- The only fold, at the end of Additional information, is a bold `<details><summary><strong>Testing and verification</strong></summary>` fold. Inside it: one sentence saying the run used stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube on bare-metal Qubes OS 4.3.2, then these decisive lines of that run in a code block (copy exactly):
```
open-url.exe sha256: d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42
-- file:// URL of calc.exe + NUL
   payload (printf format): file:///C:/Windows/System32/calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
   qrexec-client-vm exit code: 0
--- processes and markers in the Windows qube after the calls
CalculatorApp  pid=7856   started=12:57:33 title='Calculator'
cmd            pid=9192   started=12:57:36 title=''
```
- Note for the fold: these are the decisive lines of the stock run log, in order; the Edge process lines between and after them are left out.
- Inside the same fold, after the lines, one sentence with the proof page link: the full log, the full-screen screenshot of the Calculator and `cmd.exe` windows, and the run with the fix are there.
- Last line of the body, exactly: Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
