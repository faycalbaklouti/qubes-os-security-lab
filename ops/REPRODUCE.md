# Rebuilding this setup

This page explains how to rebuild, from this repository alone, the agent setup that runs the Qubes OS security audit:
which machines it uses, how its parts work together, what you need to bring, and in what order to install and start
everything. You don't need any of our accounts or the key to our encrypted bundle. You bring your own accounts and
keys, and every file that holds one of ours is published here as a template with named placeholders such as
`<GITHUB_TOKEN>`.

To restore our own setup with the decryption key, follow [`RESUME.md`](RESUME.md) instead.

## What the setup is

The audit is run by language-model agents in omo, an agent harness for coding agents (version 5.1.107). One
long-running agent, the orchestrator, decides what to work on. It hands each piece of work to a separate agent session,
a lane, and it makes every public post itself, after independent checks.

| Part | Runs on | What it does |
|---|---|---|
| Orchestrator | the workstation, one omo session started in `~/sec` | plans the work, writes the briefs, starts lanes, runs the always-on monitors, and makes every post, push and mail |
| Lanes | the lane runner (ssh alias `aws2`), one omo session per lane in `/srv/lanes/<LANE>/` | each does one task from its brief: audit code, test a patch in a lab, write a text. Lanes never post |
| Lab host | `aws`, a KVM server | runs a nested Qubes OS 4.3 VM, holds clones of every audited repository, the tracker checkout and the judge queue |
| Bare-metal Qubes hosts | `perf2bm`, `perf3bm` | real hardware for tests that need a real screen, timing or memory accounting |
| Model gateway | the workstation | holds the model providers' keys; lanes reach it through SSH tunnels |
| Public tracker | GitHub (this repository), mirrored on Radicle | everything published: advisories, proofs, working data and this folder |

The rules every agent follows are plain Markdown files. [`agents/global-AGENTS.md`](agents/global-AGENTS.md) says how
every text for people is written. [`agents/workspace-AGENTS.md`](agents/workspace-AGENTS.md) holds the audit's standing
rules: lab hygiene, which model writes and which reviews, and what may be published. The skills in
[`../skills/`](../skills/) hold the code and prose guides, with a style checker. The lane rules in
[`completion-2026-12-12/`](completion-2026-12-12/) (`BRIEF.md` and the `*-RULES.md` files) are what every lane reads
first.

### How a piece of work flows

1. The orchestrator writes a brief, a work order in Markdown, usually from one of the templates in
   [`tools/`](tools/) (`*.template.md`, with the header `REMOTE-LANE-HEADER.md`). It starts the lane with
   [`tools/remote_lane.sh`](tools/remote_lane.sh), or with [`tools/remote_chain.sh`](tools/remote_chain.sh) when a
   verifier on another model family must check the result. Queues of lanes run under
   [`tools/lane_queue.py`](tools/lane_queue.py).
2. On the lane runner, `run_lane2.sh` and `run_lane_rpc.py` drive the lane's omo session until it writes `STATUS`
   (`done` or `blocked`) and `SUMMARY.md`. Lanes reach the labs over SSH.
3. A lane with something to post doesn't post it. It writes an item into the judge queue on the lab host, as
   [`completion-2026-12-12/JUDGE-QUEUE-README.md`](completion-2026-12-12/JUDGE-QUEUE-README.md) describes.
4. Every two minutes [`tools/resubmit_apply_loop.sh`](tools/resubmit_apply_loop.sh) moves items along.
   `proof_step.py` publishes an item's proof folder to the tracker. `links_step.py` fills in links to items posted
   before it, and `models_step.py` records which model did each step. `prejudge_launcher.py` starts a judge lane,
   an agent that wrote none of the item, which writes a verdict. `holds_step.py` sends a held item back to its lane
   with the judge's reasons. On a `post` verdict, `resubmit_apply.py` (changes to our open pull requests) or
   `post_apply.py` (new comments, issues and pull requests) makes exactly the approved change and reads it back.
5. Texts are written in a clean context by [`tools/prose_writer.py`](tools/prose_writer.py) from the one-page
   [`tools/WRITER-CARD.md`](tools/WRITER-CARD.md). A model of another family critiques them with
   [`tools/council.py`](tools/council.py), following the skill `qubes-submission-council`. The style checker in
   `skills/qubes-description-quality/tools/` must pass before anything is posted.
6. Mail to public lists goes out only through a mail judge, with [`tools/mail/hsend.py`](tools/mail/hsend.py) and a
   Proton mail bridge (hydroxide).

The orchestrator also keeps about 30 monitors running, listed in
[`omo/omo-always-on.json`](omo/omo-always-on.json). Four waiters wake it when someone writes: on GitHub, by mail, in
the Matrix status room or in the forum thread. The loops run the pipeline above and the lane queues. They watch the
health of the model path, the hosts' memory and disk, and lanes that stop without a `STATUS`. They also publish:
[`tools/ops_sync.py`](tools/ops_sync.py) refreshes this folder every two hours, the working-data mirror refreshes
`work/` every 30 minutes, and encrypted backups run every six hours.

The orchestrator's omo memory holds the user's standing instructions, the agreements and lessons the agent keeps,
facts about the setup, and notes on maintainers from their public messages. A filtered snapshot is in
[`memory/`](memory/); see [`memory/README.md`](memory/README.md).

## What you need

### Machines

| Role | What we use | What it needs |
|---|---|---|
| Workstation | a Qubes OS disposable qube, Fedora 44, 4 vCPUs, about 8 GB RAM | any Linux machine of that size; it does no heavy work |
| Lane runner `aws2` | Hetzner Cloud cpx62: 16 vCPUs, 30 GB RAM, 16 GB swap, 600 GB disk, Ubuntu 24.04 | it ran up to 45 lanes at once in 30 GB of RAM; a smaller server runs fewer |
| Lab host `aws` | AWS m8i.8xlarge: 32 vCPUs, 123 GB RAM, 500 GB disk, Ubuntu 24.04 | KVM with nested virtualization (`/sys/module/kvm_intel/parameters/nested` reads `Y`); one nested lab uses 8 vCPUs and 16 GB |
| Bare-metal hosts (optional) | two OVH RISE-1 servers (Xeon E-2386G, 32 GB) with Qubes OS 4.3.2 | any machine that runs Qubes OS 4.3, only for screen, timing and memory tests |

### Accounts and keys

| Account | Used for | Template |
|---|---|---|
| Model providers (we use Anthropic, Google and OpenAI) | every agent; Claude models write code and texts, the others review and analyse | [`omo/templates/auth.json.example`](omo/templates/auth.json.example) |
| GitHub, with a token and a GPG signing key | the tracker, the GitHub watchers, issues and pull requests | `templates/home/ghub.example`, `templates/home/.gitconfig.example` |
| A cloud account for the lab host (we use AWS) | the lab host and the nested labs | `templates/home/aws.example` |
| A cloud account for the lane runner (we use Hetzner) | the lane runner and its firewall | `templates/home/hetzner.example`, `templates/home/sec/ledger/egress.conf.example` |
| Optional: OVH, Matrix, Proton, Radicle | bare-metal hosts, the status room, mailing-list sends, a peer-to-peer mirror | `templates/home/ovh.example`, `templates/home/matrix-org-tok.example`, `templates/home/.proton.example` |

[`templates/README.md`](templates/README.md) says where each template goes and which tool reads it. You also create two
private lists that are never published: `~/.config/qubes-style-denylist` holds your own host and qube names, which the
style checker refuses in public texts. `~/.config/qubes-private-correspondents` names the people you exchange private
mail with, and `ops_sync.py` refuses to run without it.

### Software

| Component | Version we run | Where |
|---|---|---|
| omo (bundles Bun 1.4.4) | 5.1.107 | workstation, lane runner |
| Python | 3.14 on the workstation, 3.12 on the servers | everywhere; the tools use the standard library unless noted below |
| pytest, boto3 | pytest 9.2.0, boto3 1.44 | workstation, in `~/sec/.venv-aws` and `~/.venvs/awsops` |
| markdown-it-py | 3.0 | workstation (Matrix posts render Markdown with it) |
| spaCy with `en_core_web_sm` | 3.8.21 and 3.8.0 | lane runner, in `/root/venv-style`, for the style checker's linguistic checks |
| Playwright with Chromium, markdown-it-py, mdit-py-plugins, Pygments | Playwright 1.66 | lane runner, in `/srv/lanes/venv-render`, for the render tool |
| git and git-lfs | 2.56 and 3.7 (workstation), 2.43 and 3.4 (lab host) | everywhere; binary files in the tracker are in Git LFS |
| GnuPG, zstd, OpenSSH | GnuPG 2.4 | workstation |
| QEMU with KVM | 8.2 | lab host |
| gh | 2.97 | workstation; optional, the tools call the GitHub API directly |
| rad (Radicle) | 1.10.3 | lab host; optional |
| hydroxide | | workstation; optional, only for mail |

## Install, in this order

The tools use the absolute paths of our machines: `/home/user` and `/tmp/opencode/completion-20261212` on the
workstation, `/srv/lanes` on the lane runner, `/srv/qubes-lab` on the lab host, and the ssh aliases `aws`, `aws2`,
`perf2bm` and `perf3bm`. The simplest rebuild keeps them all, with a user named `user` on the workstation.
[`FILES.md`](FILES.md) lists every published file with the machine and path it came from. Put each file back at that
path.

### 1. The tracker

Fork this repository. Clone your fork on the workstation and on the lab host at `/srv/qubes-lab/tracker`, and run
`git lfs install --local` in each checkout. In
[`hosts/aws/srv/qubes-lab/scripts/gate-commit-push.py`](hosts/aws/srv/qubes-lab/scripts/gate-commit-push.py), the
script that commits and pushes every change, set `URL` and the user name in `HELPER` to your fork. In
[`tools/gate_push.py`](tools/gate_push.py), list your own credential files in `SECRET_FILES`: every push is scanned for
their exact values.

### 2. The workstation

1. Install omo 5.1.107 as its documentation describes.
2. Copy the rules and skills: `agents/global-AGENTS.md` to `~/.config/opencode/AGENTS.md`, with a link to it at
   `~/.omo/agent/AGENTS.md`, and `agents/workspace-AGENTS.md` to `~/AGENTS.md`. Copy each folder of `skills/` to
   `~/.omo/agent/skills/<name>/`.
3. Configure omo. `omo/omo.jsonc` goes to `~/.omo/omo.jsonc`; it holds the model for each task category and agent, the
   memory settings and the concurrency limits. `omo/settings.json` goes to `~/.omo/agent/settings.json`; it holds the
   default model, the permissions and the fallback chains for provider errors. Copy `omo/refusal-fallback.json` to
   `~/.omo/agent/` and `omo/extensions/*.ts` to `~/.omo/agent/extensions/`. These rerun a turn on another model when
   a provider declines it, and keep the session's goal alive. Put your keys into `~/.omo/agent/auth.json` from the
   template. The model names in these files are the ones this audit used: change them to what your accounts offer.
4. Create every credential file from [`templates/`](templates/), with mode 600.
5. Copy the tools to the paths [`FILES.md`](FILES.md) gives: the orchestration tools and lane rules to
   `/tmp/opencode/completion-20261212/`, the pipeline tools to `~/sec/ledger/`, the briefs and templates to
   `~/sec/ledger/briefs/`, and the watchers to `~/sec/`.
6. Make the Python environments: `python3 -m venv ~/sec/.venv-aws && ~/sec/.venv-aws/bin/pip install pytest boto3`,
   then `python3 -m venv ~/.venvs/awsops && ~/.venvs/awsops/bin/pip install boto3`, then
   `pip install --user markdown-it-py`.
7. Load the memory snapshot as [`memory/README.md`](memory/README.md) describes. Then set `MEMORY` in
   `ops_sync.py` to your agent's memory repository, so that the snapshot here stays current.

Model calls: our providers sit behind a gateway that the workstation reaches on `localhost:4001`, in a separate
qube that holds the keys. [`tools/gw_mux_server.ts`](tools/gw_mux_server.ts) on port 4002 multiplexes the lanes' calls
onto it, and [`omo/templates/models.json.example`](omo/templates/models.json.example) points omo's providers at it.
Without a gateway, give omo your keys in `auth.json` and leave `models.json` out. The lane runner then needs its own
`auth.json` too.

### 3. The lab host

1. Install Ubuntu 24.04 with KVM, QEMU, git-lfs and pytest (`apt install qemu-system-x86 git-lfs python3-pytest`), and
   check that nested virtualization is on.
2. Make `/srv/qubes-lab/` with `scripts/`, `repos/`, `community-repos/`, `runs/completion-20261212/`, `radicle/` and
   `backups/`.
3. Copy the tracker's [`../scripts/`](../scripts/) folder and `hosts/aws/srv/qubes-lab/scripts/` into
   `/srv/qubes-lab/scripts/`. `prep-qubes-iso.sh`, `install-qubes-vm.sh` and `boot-qubes-vm.sh` build and start the
   nested Qubes OS 4.3 VM, and `dom0-exec.py` runs commands in its dom0. `gate-commit-push.py` and `public_scan.py`
   check every push, and `refresh_repos.sh` fetches the audited repositories.
4. Clone every line of [`state/aws-repos.txt`](state/aws-repos.txt) (`name|URL|commit`) into
   `/srv/qubes-lab/repos/<name>`, and every line of [`state/aws-community-repos.txt`](state/aws-community-repos.txt) into
   `/srv/qubes-lab/community-repos/<name>`.
5. Make the judge queue: `mkdir -p /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,prejudge,verdicts,held,done}`,
   and copy `completion-2026-12-12/JUDGE-QUEUE-README.md` there as `README.md`.
6. Copy `publish_proof.py`, `add_traces.py` and `gh_attach.py` into `/srv/qubes-lab/runs/completion-20261212/`. The
   workstation's publishers run them there; [`FILES.md`](FILES.md) says which copy is the lab host's.
7. Optional: set up the Radicle mirror with
   [`hosts/aws/srv/qubes-lab/radicle/README.md`](hosts/aws/srv/qubes-lab/radicle/README.md) and [`radicle.md`](radicle.md).

### 4. The lane runner

1. Install Ubuntu 24.04, add a swap file if RAM is tight, and copy the two sshd drop-ins from
   `hosts/aws2/etc/ssh/sshd_config.d/`. They drop dead tunnels within a minute and allow many SSH sessions at once.
2. Install omo 5.1.107 for root and copy the configuration: the files under `hosts/aws2/root/.omo/`, and the
   workstation's files that [`FILES.md`](FILES.md) lists as also installed on aws2. Copy the skills to
   `/root/.omo/agent/skills/` and put `auth.json` last, with `umask 077`.
3. Copy the lane tools and rules into `/srv/lanes/`, as [`FILES.md`](FILES.md) lists them: `run_lane2.sh`,
   `run_lane_rpc.py`, `council.py`, `prose_writer.py`, `lane_stop.sh`, `lane_idle.sh`, the `run_chain` scripts,
   `writer_gemini_guard.py`, `WRITER-CARD.md`, `verify-template.md`, `rules/`, `tools/` and `AGENTS.md`.
4. Make the style environment: `python3 -m venv /root/venv-style`, then
   `/root/venv-style/bin/pip install spacy==3.8.21 pytest` and
   `/root/venv-style/bin/python -m spacy download en_core_web_sm`.
5. Make the render environment as
   [`hosts/aws2/srv/lanes/tools/README.md`](hosts/aws2/srv/lanes/tools/README.md) describes: `python3 -m venv
   /srv/lanes/venv-render`, install `playwright markdown-it-py mdit-py-plugins pygments` into it, and run
   `PLAYWRIGHT_BROWSERS_PATH=/srv/lanes/venv-render/ms-playwright /srv/lanes/venv-render/bin/playwright install chromium`.
   The tool's vendored GitHub stylesheet, fonts and icons (`/srv/lanes/tools/vendor/`, about 14 MB) are not in this
   repository. They come from the github-markdown-css and Octicons projects.
6. Give the runner its own SSH key and authorize it on the lab host and the lab dom0s. Use
   `hosts/aws2/root/.ssh/config.example` for the aliases the lanes use.
7. With a gateway, install `hosts/aws2/etc/systemd/system/gw-mux-client.service` and `tools/gw_mux_client.ts` (in
   `/srv/lanes/tools/`). The client listens on `127.0.0.1:4002` and forwards over four reverse tunnels, which the
   workstation opens with `tools/gw_mux_tunnels.sh aws2`.

### 5. The bare-metal hosts (optional)

Install Qubes OS 4.3.2 with root SSH into dom0. Our OVH servers were set up with
[`tools/cloud/deploy-image.sh`](tools/cloud/deploy-image.sh), with notes in [`tools/cloud/HOST.md`](tools/cloud/HOST.md).
Lanes share these hosts through lock files in `/root/e2e/`. They take `flock /root/e2e/LOCK` for changes to all of
dom0 and `LOCK.display` for the screen, log every dom0 package swap in `SWAP.log`, and keep their files in
`/root/e2e/<lane>/`, as `completion-2026-12-12/BRIEF.md` describes.

## Start it and check that it works

Start omo in `~/sec`. In the session, start every entry of `waiters_restart_after_each_wake` and `loops` in
[`omo/omo-always-on.json`](omo/omo-always-on.json) from an eval cell with
`tool.monitor({ description, command, filter, persistent: true })`. Skip the section `paused_while_lanes4_down`. The
four waiters exit when they report something; handle the report, then start the same waiter again. Recreate the
entries of `scheduled_prompts_utc` with omo's scheduled prompts if you need them.

Then check each part:

1. On the lane runner, `curl -s http://127.0.0.1:4002/_mux/stats` answers with the tunnel counters. This applies only
   with a gateway.
2. Start a first lane from a smoke brief. Copy
   [`tools/examples/REMOTE-SMOKE-20261214.prompt.md`](tools/examples/REMOTE-SMOKE-20261214.prompt.md) and replace its
   lane name `REMOTE-SMOKE-20261214` with yours, for example `SMOKE-1`, then run
   `bash ~/sec/ledger/remote_lane.sh SMOKE-1 anthropic/claude-opus-5-5 high smoke.md` with a model you have. Within a
   few minutes `/srv/qubes-lab/runs/completion-20261212/SMOKE-1/STATUS` on the lab host reads `done`, and the
   lane-status monitor prints `LANE-STATUS SMOKE-1 done`. The other briefs in [`tools/examples/`](tools/examples/)
   check that a monitor can wake a lane (`RPC-SMOKE`), the lane driver (`DRIVER-SMOKE`), and a lane with its verifier
   (`CHAIN-SMOKE`, started with `remote_chain.sh`).
3. On the lane runner, `/srv/lanes/tools/render_md.py --selftest` passes. So does
   `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind comment --repo QubesOS/qubes-issues note.md`
   on a short text of yours.
4. On the workstation, `python3 /tmp/opencode/completion-20261212/ops_sync.py --check` stages this folder on the lab
   host and scans it with `public_scan.py`. It prints `scanned ... text files under ops/ ...: 0 hits`, then resets
   without pushing. The same command without `--check` pushes.

## What this repository leaves out

Secrets are left out: API keys, tokens, SSH keys, the commit-signing key and the mail bridge login. Ours are in the
encrypted bundle [`secrets/resume-secrets.tar.gpg`](secrets/), which only we can open; you make yours from the
templates.

Identifying details are replaced by placeholders in every file of this folder: host addresses, cloud instance and
account IDs, private server names, e-mail addresses other than public project and list addresses, and cost figures.
You will see `<host-ip>`, `<public-ip>`, `<email>`, `<cost>`, `<aws-instance-id>`, `<ovh-server>` and
`<third-party server>`. [`tools/public_scan.py`](tools/public_scan.py) scans the whole folder before every push, and
`ops_sync.py` refuses to push on any finding.

Private material is left out: the transcripts of the agent sessions (kept in encrypted backups), private mail and
everything quoted from it, the user's raw messages, the state of the work in progress, and cost and account notes.

About a thousand single-item briefs are left out: the work orders for one finding, pull request or reply each. Their
templates are here. The briefs themselves quote maintainers' threads and mail item by item, and what the lanes
produced is mirrored in `work/`.

Third-party software is left out: omo itself, the model gateway, and the render tool's vendored stylesheet and fonts.
