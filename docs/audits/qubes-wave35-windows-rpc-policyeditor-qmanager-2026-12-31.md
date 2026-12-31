# Wave 35: Windows RPC agent, Linux file tree helpers, policy editor and Qubes Manager

This wave audited Windows remote call and agent services, Linux file tree and update helpers, and desktop policy editor and manager workflows in six Qubes OS repositories. It found no break of a Qubes security boundary that would qualify for a bulletin, and it published 30 defensive commits in two proof bundles that stay in this tracker.

Nothing was sent upstream. No Windows qube was built, and the desktop checks ran in a container without a live Qubes OS system.

## Bundle 1: Windows agent and Linux agent

The Windows agent passed URLs and arguments from other qubes to the shell and started some commands as SYSTEM. The Linux agent had smaller bugs in the update check, the file tree check and a dnf plugin. One Windows patch is held back until it runs on a live Windows qube.

| Repository | Commits | What it covers |
|---|---|---|
| `qubes-core-agent-windows` | 5 | URL scheme check, argument decoding, argument quoting, command start for users who are not logged on |
| `qubes-core-agent-linux` | 6 | dnf plugin import, dom0 update check errors, file tree symlink check, three test commits |

Read the [bundle README](../../proofs/qubes-defensive-windows-rpc-agent-linux-fstree-updates-20261231/README.md) for the patches, the harnesses and the held back patch.

## Bundle 2: policy editor, Global Config, Qubes Manager and desktop helpers

These bugs lose a setting the user made or fail closed. Two are hardening: the saved backup profile is no longer readable by every local user, and the PDF converter wrappers no longer take a file name that starts with a dash for an option.

| Repository | Commits | What it covers |
|---|---|---|
| `qubes-desktop-linux-manager` | 8 | Policy editor includes, disposable targets, device categories, desktop file comments |
| `qubes-manager` | 5 | Expired firewall rules, backup profile permissions, restore window |
| `qubes-app-linux-pdf-converter` | 4 | File names starting with a dash, OCR language, OCR arguments |
| `qubes-desktop-linux-i3-settings-qubes` | 2 | Terminal qube name, status bar crash |

Read the [bundle README](../../proofs/qubes-defensive-policyeditor-globalconfig-qmanager-i3-20261231/README.md) for the patches, the checks and the parts left out on purpose.

## Why none of it is a bulletin

Qubes Windows Tools is outside the bulletin scope. The `qubes.VMExec` service is a full control service that the default policy denies between AppVMs. The desktop bugs need a local user or a setting the user made. Each item fails closed or loses a setting, so each is filed as a bug.

## What was and was not tested

| Area | Result |
|---|---|
| Windows agent | The harnesses run the real source files on Linux against a small model of Windows. |
| Windows build | No Windows qube was built, so the agents were not linked or run there. |
| Desktop tools | The tests ran in a container with stand-in objects for `qubesd`. |
| Live Qubes OS | No window was clicked through on a live Qubes OS system. |
| Base commits | Each harness fails on the base commits and passes with the patches. |

## Open points

- One Windows patch for the `qrexec_trigger` pipe is held back until it runs on a live Windows qube.
- The tags in the Windows bundle are proposals, and no separate priority judge has rated them.
- Twenty-two `qubes-manager` tests fail on the base commit in the container and are unrelated.

## Check it

Each bundle has a `verify.sh` script. It applies the patches to a clean clone of the base commits and compares the trees with `trees.json`. It then runs the harnesses on the base tree, where they must fail, and on the patched tree, where they must pass. The `verification.log` file in each bundle shows one full run.

<details><summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the bugs | Gemini 4 Neon and Gemini 4 Carbon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Review of the patches and this page | Gemini 4 Carbon and Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and docs, and Carbon and Neon reviewed them, without hand checks.
