# qubes-mcp 1.2.0: test record for three reports

Three reports about qubes-mcp 1.2.0 rest on one test run, and this folder holds its record.

Target: [alex-schose/qubes-mcp](https://github.com/alex-schose/qubes-mcp) 1.2.0, commit `9bf3b7df5118df678fe6c02333120580f17542f5`, which was still `main` on 14 Dec 2026.

Each report has its own page:

| Report | Page |
|---|---|
| The hub can write the firewall of a clone of a lead on the lead's gateway | [lead-clone.md](lead-clone.md) |
| The hub or a lead can make dom0 recolour the dom0 user's PNG files | [menu-items.md](menu-items.md) |
| The hub and AI qubes can test whether a guessed qube name exists | [name-probes.md](name-probes.md) |

## Where it ran

One bare-metal Qubes OS 4.3.2 machine, 14 Dec 2026, Xen 4.19.6. KSM was off (`ksm_run=0`), and no claim on these pages depends on memory or timing. Packages, from [traces/environment.txt](traces/environment.txt):

```text
qubes-core-dom0 4.3.53-1
qubes-core-qrexec-dom0 4.3.15-1
qubes-desktop-linux-common 4.3.1-1
qubes-core-admin-client 4.3.36-1
qubes-core-admin-addon-whonix 4.3.7-1
qubes-notification-daemon 1.1.2-1
```

## What ran

One script installed four builds in a row with the installer of the project, `deploy/install.sh`, and repeated the checks after each install. After the second prototype it repeated only the name-probe checks. Each page lists the targets used in each run.

| Run | Build |
|---|---|
| before | 1.2.0 as released ([traces/install-1.2.0.txt](traces/install-1.2.0.txt)) |
| after, first prototype | 1.2.0 plus five prototype changes installed together |
| after, second prototype | the first prototype with its name-probe rule change replaced by the rule shape described on the name-probes page |
| reverted | 1.2.0 as released, installed again |

The first prototype has five changes. Two are described on the lead-clone and menu-items pages. One is a first rule change for the name probes, which turned out incomplete. Two belong to findings that are not security issues and are not reported.

The prototype changes are not published here. They only tested a direction, and a fix would be written and tested again for a pull request. Each page says exactly what the tested change does.

## Setup

- A hub qube without a network. No birth egress is set: line 44 of [traces/install-1.2.0.txt](traces/install-1.2.0.txt) reads `birth egress: not set`.
- Two enrolled gateways. `gw-lead` has no upstream. `gw-tor` is an anonymising gateway whose upstream is `tor-upstream`.
- Project `alpha`, created with `qmcp project create alpha --lead-template ai-template --lead-netvm gw-lead --model 192.0.2.1:443 --template ai-template --network none --quota 10G`. The lead is `ai-alpha-lead`. It spawned a worker `ai-alpha-w1` with the label red.
- A visible anonymous project and a hidden anonymous project, both on `gw-tor`. The leads appear as `ai-anonvis-lead` and `ai-anonhid-lead`.
- `ai-hub-w1` and `ai-hub-whonix`, managed qubes of the hub with the label red. The script created both in dom0 with no network (`qvm-prefs <name> netvm ''`) and then ran `qmcp manage <name>`. The second carries the tags `anon-vm` and `sdwdate-gui-client`, as a qube on a Whonix workstation template does.
- `personal`, a qube outside AI space with the label green.

## How the calls were made

The script ran every call as `/usr/lib/qubes/qrexec-client-vm <target> <service>` inside the calling qube, from Python, with the input that each page shows. It logged the exit code and the standard output of each call.

## Names

The machine is shared, so the run used unique qube names. The traces here replace them consistently:

| In the traces | Role |
|---|---|
| `mcp-control` | the hub |
| `personal` | a qube outside AI space |
| `ai-template`, `ai-template-hidden`, `ai-template-unused` | guarded templates in AI space |
| `gw-lead`, `gw-tor` | the two enrolled gateways |
| `tor-upstream`, `clearnet-upstream` | network-providing qubes used as the upstream of `gw-tor` |
| `ai-anonvis-lead`, `ai-anonhid-lead` | the leads of the two anonymous projects, whose real labels were random |
| `picture.png`, `app.png` | test PNGs created by the script |

The run labels of the script were changed to "RUN:", the installs to "first prototype" and "second prototype", and the section numbers were dropped. The boot ID is removed. Nothing else in the traces was edited. Each trace file holds the sections of one run that belong to one report.

## Limits that hold for all three pages

- The after runs had all prototype changes of that build installed together. So "normal use still worked" ([traces/normal-use.after-first-prototype.txt](traces/normal-use.after-first-prototype.txt)) is a statement about the combined build.
- No desktop notices or dialogs were captured. Statements about them say where they come from.
- An earlier run of the same findings on a second bare-metal machine gave the same before results. Its logs are not in this folder.

Models used: run and traces by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, pages by Claude Fable 5.2 and Claude Opus 5.5.
