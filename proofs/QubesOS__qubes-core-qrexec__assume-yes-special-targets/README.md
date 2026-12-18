# qubes-core-qrexec: `--assume-yes-for-ask` denies calls to special targets (tracker record only)

The policy tool denies a call to a special target such as a new disposable when it is told to answer every prompt with yes, although the policy has an ask rule that allows it. From the code, the policy daemon evaluates calls the same way for its `policy.EvalSimple` and `policy.EvalGUI` services, so they would answer such a call with a denial too. Only the command-line tool was run. The call fails closed, so this is a low-priority functional bug without security impact. No open user report was found, so it stays in this tracker, as [the maintainers asked on qubes-devel](https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) for bugs found only by code analysis.

## Result

The check runs `qrexec-policy-exec --assume-yes-for-ask --just-evaluate anon-whonix @dispvm qubes.OpenInVM+`.

| Package | Result |
|---|---|
| Stock (`4.3.15-1.fc41`) | **`denied: target @dispvm is not a valid choice`** (`EXIT=1`) |
| Patched script (restored after test) | `EXIT=0` (allowed) |

Raw logs: [`before-stock-4.3.15-1.txt`](before-stock-4.3.15-1.txt) and [`after-patched-4.3.15-1.txt`](after-patched-4.3.15-1.txt).

## The patch

[`fix.patch`](fix.patch) changes `AssumeYesForAskResolution`. It resolves `@default`, `@dispvm`, `@adminvm`, `uuid:` targets and explicit `ask target=` redirects before it checks the target against the list of allowed targets. It applies cleanly to upstream `main` `af105736920a03d5ad1baa4c0406c67578404d20`, verified with `git apply --check`.

## Environment

- Qubes OS 4.3.2 nested under KVM (`hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`). KSM was on at the outer host. The test measures pass or fail, not a timing or memory figure.
- Package: `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, with the shipped `/etc/qubes/policy.d/80-whonix.policy`.
- The second run used the patched `qrexec_policy_exec.py` in place of the installed file. The test then restored the original file.

Models used: finding by a model that no record names, verification by Gemini 4 Neon, patch by Gemini 4 Neon from a draft by a model that no record names, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
