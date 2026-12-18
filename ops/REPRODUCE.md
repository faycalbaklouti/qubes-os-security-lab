# Rebuilding this setup

This page explains how to rebuild, from this repository alone, the agent setup that runs the Qubes OS security audit.
It says which machines the setup uses and how its parts work together. It also says what you need to bring and in
what order to install and start everything. You don't need any of our accounts or the key to our encrypted bundle. You bring your
own accounts and keys. Every file that holds one of ours is published here as a template with named placeholders such
as `<GITHUB_TOKEN>`.

To restore our own setup with the decryption key, follow [`RESUME.md`](RESUME.md) instead.

## What the setup is

The audit is run by language-model agents in omo, an agent harness for coding agents. omo is a separate product and
isn't in this repository. It is built on [Senpi](https://github.com/code-yeongyu/senpi), a fork of the pi coding agent.
We install its standalone Linux build, which keeps each version in `~/.omo/binary-runtime/<version>/`. We run version
5.1.141 on the workstation and 5.1.107 on the lane runner.

One long-running agent, the orchestrator, decides what to work on. It hands each piece of work to a separate agent
session, a lane, and it makes every public post itself, after independent checks.

- The orchestrator is one omo session, started in `~/sec` on the workstation. It plans the work, writes the briefs,
  starts lanes, runs the always-on monitors, and makes every post, push and mail.
- Lanes run on the lane runner (ssh alias `aws2`), one omo session per lane in `/srv/lanes/<LANE>/`. Each does one task
  from its brief: audit code, test a patch in a lab, or write a text. Lanes never post.
- The lab host (`aws`) is a KVM server. It runs a Qubes OS 4.3 VM and holds clones of every audited repository, the
  tracker checkout and the judge queue.
- Two bare-metal Qubes hosts (`perf2bm`, `perf3bm`) take the tests that need a real screen, timing or memory
  accounting.
- A model gateway in a separate qube holds the model providers' keys. The workstation passes every model call to it,
  and lanes reach the workstation through SSH tunnels.
- The public tracker is this repository on GitHub, mirrored on Radicle. It holds everything published: advisories,
  proofs, working data and this folder.

The rules every agent follows are plain Markdown files. [`agents/global-AGENTS.md`](agents/global-AGENTS.md) says how
every text for people is written. [`agents/workspace-AGENTS.md`](agents/workspace-AGENTS.md) holds the audit's standing
rules: lab hygiene, which model writes and which reviews, and what may be published. The skills in
[`../skills/`](../skills/) hold the code and prose guides, with a style checker. Every lane first reads the lane rules
in [`completion-2026-12-12/`](completion-2026-12-12/): `BRIEF.md` and the `*-RULES.md` files.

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
4. Every two minutes [`tools/resubmit_apply_loop.sh`](tools/resubmit_apply_loop.sh) moves items along, in this order.
   `proof_step.py` publishes an item's proof folder to the tracker. `models_step.py` records which model did each step,
   and `links_step.py` fills in links to items posted before it. `prejudge_launcher.py` starts a judge lane, an agent
   that wrote none of the item, which writes a verdict. `holds_step.py` sends a held item back to its lane with the
   reasons for the hold. For a `post` verdict, `resubmit_apply.py` changes one of our open pull requests, and
   `post_apply.py` posts a new comment, issue or pull request. Each makes exactly the approved change and reads it back.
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
`work/` every 30 minutes, and encrypted backups run every six hours. [Start it](#start-it-and-check-that-it-works)
below says which of them a rebuild needs.

The orchestrator's omo memory holds the standing instructions from the user, the agreements and lessons the agent keeps,
facts about the setup, and notes on maintainers from their public messages. A filtered snapshot is in
[`memory/`](memory/); see [`memory/README.md`](memory/README.md).

## What you need

### Machines

- The workstation is a Qubes OS disposable qube with Fedora 44, 4 vCPUs and about 8 GB of RAM. Any Linux machine of
  that size works, because it does no heavy work. [Model calls](#model-calls) says what changes outside Qubes OS.
- The lane runner `aws2` is a Hetzner Cloud cpx62 with 16 vCPUs, 30 GB of RAM, 16 GB of swap and a 600 GB disk, on
  Ubuntu 24.04. It ran up to 45 lanes at once, and a smaller server runs fewer.
- The lab host `aws` is an Amazon EC2 m8i.8xlarge with 32 vCPUs, 123 GB of RAM and a 500 GB disk, on Ubuntu 24.04. The
  lab scripts start its Qubes OS VM with 16 vCPUs and 32 GB of RAM (`-smp 16 -m 32768`) on a 120 GB disk image. They
  pass `-cpu host,+vmx`, so the host needs an Intel CPU with nested virtualization:
  `/sys/module/kvm_intel/parameters/nested` reads `Y`.
- The bare-metal hosts are optional: two OVH RISE-1 servers (Xeon E-2386G, 32 GB) with Qubes OS 4.3.2. Any machine
  that runs Qubes OS 4.3 works. They only take the screen, timing and memory tests.

### Accounts and keys

- Accounts with the model providers whose models [`omo/omo.jsonc`](omo/omo.jsonc) and
  [`omo/settings.json`](omo/settings.json) name. We use three providers: the models of one write the code and the
  texts, and those of the other two review and analyse. Template: `omo/templates/auth.json.example`.
- A GitHub account with a token and a GPG signing key, for the tracker, the GitHub watchers, issues and pull requests.
  Templates: `templates/home/github.example` and `templates/home/.gitconfig.example`.
- A cloud account for the lab host (we use Amazon Web Services). Template: `templates/home/aws.example`.
- A cloud account for the lane runner and its firewall (we use Hetzner). Templates: `templates/home/hetzner.example`
  and `templates/home/sec/ledger/egress.conf.example`.
- Optional accounts: OVH for bare-metal hosts, Matrix for the status room, Proton for mailing-list sends, and Radicle
  for a peer-to-peer mirror. Templates: `templates/home/ovh.example`, `templates/home/matrix-org-tok.example` and
  `templates/home/.proton.example`.

[`templates/README.md`](templates/README.md) says where each template goes and which tool reads it. You also create
two private lists that are never published, each from its template.
`templates/home/.config/qubes-style-denylist.example` becomes `~/.config/qubes-style-denylist`, which holds your own
host and qube names: the style checker refuses them in public texts.
`templates/home/.config/qubes-private-correspondents.example` becomes `~/.config/qubes-private-correspondents`, which
names the people you exchange private mail with. `ops_sync.py` refuses to run without it.
If you want to hold some lane files back from the public `work/` mirror, list them in `~/sec/ledger/work_sync.exclude`,
made from `templates/home/sec/ledger/work_sync.exclude.example`; without that file, nothing is held back.

### Software

| Component | Version we run, and where |
|---|---|
| omo, which bundles Bun | 5.1.141 on the workstation, 5.1.107 on the lane runner |
| Python | 3.14 on the workstation, 3.12 on the servers. The tools use only the standard library unless noted here |
| pytest and boto3 | 9.2.0 and 1.44 on the workstation, in `~/sec/.venv-aws` and `~/.venvs/awsops` |
| markdown-it-py | 3.0 on the workstation, for Markdown in Matrix posts |
| spaCy with `en_core_web_sm` | 3.8.21 and 3.8.0 on the lane runner, in `/root/venv-style`, for the style checker |
| Playwright with Chromium, markdown-it-py, mdit-py-plugins, Pygments | 1.66.0, 4.3.0, 0.7.0 and 2.21.0 on the lane runner, in `/srv/lanes/venv-render`, for the render tool |
| git and git-lfs | 2.56 and 3.7 on the workstation, 2.43 and 3.4 on the lab host |
| GnuPG, zstd, OpenSSH | GnuPG 2.4 on the workstation |
| QEMU with KVM | 8.2 on the lab host |
| gh | 2.97 on the workstation. Optional: the tools call the GitHub API directly |
| rad (Radicle) | 1.10.3 on the lab host. Optional |
| hydroxide | on the workstation. Optional, only for mail |

## Install, in this order

The tools use the absolute paths of our machines: `/home/user` and `/tmp/opencode/completion-20261212` on the
workstation, `/srv/lanes` on the lane runner, `/srv/qubes-lab` on the lab host, and the ssh aliases `aws`, `aws2`,
`perf2bm` and `perf3bm`. The simplest rebuild keeps them all, with a user named `user` on the workstation.
[`FILES.md`](FILES.md) lists every published file with the machine and path it came from. Put each file back at that
path.

### 1. The tracker and our names

Fork this repository. Clone your fork on the workstation and on the lab host at `/srv/qubes-lab/tracker`, and run
`git lfs install --local` in each checkout. In
[`hosts/aws/srv/qubes-lab/scripts/gate-commit-push.py`](hosts/aws/srv/qubes-lab/scripts/gate-commit-push.py), the
script that commits and pushes every change, set `URL` and the user name in `HELPER` to your fork. In
[`tools/gate_push.py`](tools/gate_push.py), list your own credential files in `SECRET_FILES`: every push is scanned for
their exact values.

The tools also name our own accounts, so replace them with yours before you start anything. Our GitHub login
`faycalbaklouti` and the tracker name `faycalbaklouti/qubes-os-security-lab` appear in about 30 tools and in several
brief templates, which `grep -rl faycalbaklouti ops/tools ops/hosts ops/omo` lists. The commit-signing key
`C639016166787AC6` is named in `resubmit_apply.py` and, for the encrypted bundle, in `ops_sync.py`. The commit address
`133955468+faycalbaklouti@users.noreply.github.com` is in `resubmit_apply.py` and `refresh_submissions_job.py`.
`resubmit_apply.py`, whose settings `post_apply.py` reuses, reads `RESUBMIT_GIT_NAME`, `RESUBMIT_GIT_EMAIL`,
`RESUBMIT_SIGNING_KEY` and `RESUBMIT_TOKEN_FILE` from the environment, so you can set those instead. `ME`, at the top
of that file, is the login whose reviews and comments count as ours. The Proton address `uugzozefng@proton.me` is in
the mail tools, the mail watcher, `gate_push.py` and the allow-list of `public_scan.py`. For your Matrix status room,
set `ME`, `ALIAS_LOCAL` and the room topic in `cmd_create()` of `tools/matrix/matrix_bot.py`. Delete our
`matrix-state.json` if you copied it, then run `python3 matrix_bot.py create` once: it makes the room and writes a new
state file. For your forum thread, set `TOPIC` in `tools/matrix/forum_watch.py` (ours is 44428) and change the user
name `burazicu` that it labels as the user.

### 2. The workstation

1. Install omo, as [What the setup is](#what-the-setup-is) describes.
2. Copy the rules and skills. `agents/global-AGENTS.md` goes to `~/.config/opencode/AGENTS.md`, with a link to it at
   `~/.omo/agent/AGENTS.md`, and `agents/workspace-AGENTS.md` goes to `~/AGENTS.md`. Put each skill where
   [`FILES.md`](FILES.md) says. `skills/clear-human-communication/` and `skills/qubes-maintainer-review/` go to
   `~/.config/opencode/skills/<name>/`, with a link to each at `~/.omo/agent/skills/<name>`. The other three skills go
   to `~/.omo/agent/skills/<name>/`.
3. Configure omo. `omo/omo.jsonc` goes to `~/.omo/omo.jsonc`. It holds the model for each task category and agent,
   the memory settings and the concurrency limits. `omo/settings.json` goes to `~/.omo/agent/settings.json`. It holds
   the default model, the permissions and the fallback chains for provider errors. Copy `omo/refusal-fallback.json` to
   `~/.omo/agent/` and `omo/extensions/*.ts` to `~/.omo/agent/extensions/`. These rerun a turn on another model when
   a provider declines it, and keep the session's goal alive. Put your keys into `~/.omo/agent/auth.json` from the
   template. The model names in these files are the ones this audit used: change them to what your accounts offer.
4. Create every credential file from [`templates/`](templates/), with mode 600.
5. Make the SSH keys that [`ssh-config.example`](ssh-config.example) names: `ssh-keygen -t ed25519 -f
   ~/.ssh/qubes-aws-ed25519`, and `~/.ssh/perf2-bm-ed25519` and `~/.ssh/perf3bm-push` for the bare-metal hosts.
   Authorize each public key in `~/.ssh/authorized_keys` of the user that its host entry logs in as. Copy
   `ssh-config.example` to `~/.ssh/config`, write each host's address in its `HostName` line, and make the folder for
   shared connections with `mkdir -m 700 ~/.ssh/cm`. `ops_sync.py` reads the addresses in `~/.ssh/config` and
   `~/.ssh/known_hosts` to scrub them from everything it publishes, and it stops when it finds none.

   The entries `dom0` and `dom0-raw` reach the lab VM's dom0 through `/srv/qubes-lab/vm/mux/proxy.sh` on the lab host,
   and so does the `dom0` entry of the lane runner. That script isn't published. With the published files, run dom0
   commands on the lab host with `/srv/qubes-lab/scripts/dom0-exec-locked.sh '<command>' [timeout]`. It types the
   command on the root console of dom0 through the `hvc1` socket of the VM, prints the output and returns its exit
   code. The
   other entries are extra or retired hosts that a rebuild doesn't need: `e2e1`, `aws3` and `aws4` with their lab
   dom0s, `lanes4` and `aws7`. Those lab dom0s are reached through `/srv/e2e/scripts/dom0-ssh-proxy.sh`, which isn't
   published either.
6. Copy the tools to the paths [`FILES.md`](FILES.md) gives. The orchestration tools and lane rules go to
   `/tmp/opencode/completion-20261212/`, the pipeline tools to `~/sec/ledger/` and the briefs and templates to
   `~/sec/ledger/briefs/`. The watchers go to `~/sec/`, and the cloud and mail tools to `~/perf2/bm/` and
   `~/perf2/mail/`.
7. Make the Python environments: `python3 -m venv ~/sec/.venv-aws && ~/sec/.venv-aws/bin/pip install pytest boto3`,
   then `python3 -m venv ~/.venvs/awsops && ~/.venvs/awsops/bin/pip install boto3`, then
   `pip install --user markdown-it-py`.
8. Load the memory snapshot as [`memory/README.md`](memory/README.md) describes. Then set `MEMORY` in
   `ops_sync.py` to your agent's memory repository, so that the snapshot here stays current.

#### Model calls

Our model providers sit behind a gateway in a separate qube that holds the keys.
[`tools/gw_mux_server.ts`](tools/gw_mux_server.ts) runs on the workstation and listens on `127.0.0.1:4002`. It passes
every call to the gateway through Qubes' qrexec, with `qrexec-client-vm '' qubes.ConnectTCP+4001`, which reaches port
4001 of the gateway qube. For a gateway that you reach over plain HTTP, pass `upstreamUrl` to the `createMuxServer()`
call at the end of that file. With a gateway, install
[`omo/templates/models.json.example`](omo/templates/models.json.example) as `~/.omo/agent/models.json` on the
workstation and as `/root/.omo/agent/models.json` on the lane runner. It points omo's providers at port 4002.

Without a gateway, give omo your keys in `auth.json` on both machines. Then replace every model name that starts with
`ai-gateway`, the names of our gateway's providers, with a name your accounts offer. They are in `omo.jsonc`,
`settings.json` and `refusal-fallback.json` on both machines (`omo/` and `hosts/aws2/root/.omo/`), and in
`run_lane2.sh`, `fable_gate.sh`, `prose_writer.py`, `council.py` and `launch_wave.mjs`. `ops_sync.py` still reads
`~/.omo/agent/models.json` to build the published template, so keep that file. `{"providers": {}}` is enough, because
omo uses the file only to add or override providers (omo's `docs/models.md`).

### 3. The lab host

1. Install Ubuntu 24.04 with KVM and the packages the lab scripts call:
   `apt install qemu-system-x86 qemu-utils git-lfs python3-pytest dosfstools mtools xorriso fdisk gnupg curl`. Check
   that nested virtualization is on.
2. Make `/srv/qubes-lab/` with `scripts/`, `repos/`, `community-repos/`, `runs/completion-20261212/`, `radicle/` and
   `backups/`.
3. Copy the tracker's [`../scripts/`](../scripts/) folder and `hosts/aws/srv/qubes-lab/scripts/` into
   `/srv/qubes-lab/scripts/`, and also [`tools/refresh_repos.sh`](tools/refresh_repos.sh), which
   [`FILES.md`](FILES.md) lists only once. `prep-qubes-iso.sh` downloads the Qubes OS 4.3.2 ISO, checks its signature
   and writes the unattended install settings. `install-qubes-vm.sh` installs Qubes OS into a 120 GB disk image, and
   `boot-qubes-vm.sh` starts the VM. `dom0-exec.py` and `dom0-exec-locked.sh` run commands on its dom0 console.
   `gate-commit-push.py` checks and pushes every change to the tracker, `public_scan.py` scans a tracker path for
   private data, and `refresh_repos.sh` fetches the audited repositories.
4. Clone every line of [`state/aws-repos.txt`](state/aws-repos.txt) (`name|URL|commit`) into
   `/srv/qubes-lab/repos/<name>`, and every line of [`state/aws-community-repos.txt`](state/aws-community-repos.txt) into
   `/srv/qubes-lab/community-repos/<name>`.
5. Make the judge queue: `mkdir -p /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,prejudge,verdicts,held,done}`,
   and copy `completion-2026-12-12/JUDGE-QUEUE-README.md` there as `README.md`.
6. Copy `publish_proof.py`, `add_traces.py` and `gh_attach.py` into `/srv/qubes-lab/runs/completion-20261212/`. The
   publishers on the workstation run them there, and [`FILES.md`](FILES.md) says which copy is the lab host's.
7. Make the list of extra addresses that `ops_sync.py` scrubs from everything it publishes:
   `install -m 600 /dev/null /srv/qubes-lab/runs/completion-20261212/.extra-scrub-ips`. Put in it, one per line, every
   address of yours that must never appear in public, such as the workstation's public address. `ops_sync.py` stops
   when the file can be read by others or lists no address. It also reads the lab host's name. On Amazon EC2 that name
   is `ip-A-B-C-D`, and the private address `A.B.C.D` in it is scrubbed too. On another provider, list the host's
   private address in the file instead, and in `own_pattern()` of `ops_sync.py` replace the `try` block that checks the
   name with `own = set()`.
8. Optional: set up the Radicle mirror with
   [`hosts/aws/srv/qubes-lab/radicle/README.md`](hosts/aws/srv/qubes-lab/radicle/README.md) and [`radicle.md`](radicle.md).

### 4. The lane runner

1. Install Ubuntu 24.04, and add a swap file if RAM is tight. Copy the two sshd drop-ins from
   `hosts/aws2/etc/ssh/sshd_config.d/` into `/etc/ssh/sshd_config.d/` and run `systemctl reload ssh`. They drop dead
   tunnels within a minute and allow many SSH sessions at once. [`hosts/aws2/root/pkgs.txt`](hosts/aws2/root/pkgs.txt)
   lists the packages on our runner, and [`hosts/aws2/root/setup.sh`](hosts/aws2/root/setup.sh) is the script that
   installed them. It also adds a user `ubuntu` and turns on kernel samepage merging.
2. Install omo for root and copy its configuration: the files under `hosts/aws2/root/.omo/`, and the workstation's
   files that [`FILES.md`](FILES.md) lists as also installed on aws2, such as `agents/global-AGENTS.md` as
   `/root/.omo/agent/AGENTS.md`. In `hosts/aws2/root/.omo/agent/settings.json`, replace the defaults
   `"defaultProvider": "refusal-sim"` and `"defaultModel": "cyber"` with a real model, such as the default in
   `omo/settings.json`. Those two are a test fixture of the refusal fallback (`omo/tests/refusal-sim.ts`). Copy all five
   skills, links resolved, to `/root/.omo/agent/skills/<name>/`, copy your `~/.config/qubes-style-denylist` to
   `/root/.config/qubes-style-denylist`, and put `auth.json` last, with `umask 077`. The runner's tools call
   `/root/.omo/binary-runtime/5.1.107/omo` directly. With another version, change that path in `run_lane_rpc.py`,
   `prose_writer.py`, `council.py`, `lane_idle.sh` and `fable_gate.sh`, and in the aws2 memory guard of
   `omo/omo-always-on.json`.
3. Copy the lane tools and rules into `/srv/lanes/` under the names [`FILES.md`](FILES.md) gives for aws2.
   `tools/run_lane.sh`, `tools/run_lane2.sh`, `tools/run_lane_rpc.py`, `tools/run_chain.sh`, `tools/run_chain2.sh`,
   `tools/council.py`, `tools/prose_writer.py`, `tools/lane_stop.sh`, `tools/lane_idle.sh`,
   `tools/writer_gemini_guard.py` and `tools/WRITER-CARD.md` keep their names. `tools/REMOTE-VERIFY-TEMPLATE.md`
   becomes `verify-template.md`, and `agents/workspace-AGENTS.md` becomes `AGENTS.md`. The lane rules go into `rules/`:
   `completion-2026-12-12/BRIEF.md` and the `*-RULES.md` files next to it. The proof rules are the exception, because
   the runner's copy differs: it is in `hosts/aws2/srv/lanes/rules/`, next to a backup file you can skip. The render
   tool and its README go into `tools/` from `hosts/aws2/srv/lanes/tools/`, and
   `hosts/aws2/srv/lanes/DOCS-FABLE.template.md` goes into `/srv/lanes/`.
4. Make the folders that `prose_writer.py` runs its writer sessions in: `mkdir -p /srv/lanes/writer-agent
   /srv/prose-writer`. It points omo's agent folder (`OMO_CODING_AGENT_DIR`) at `writer-agent/`, so that a writer sees
   none of our rules. Link the credentials and settings into it with
   `ln -s /root/.omo/agent/{auth.json,settings.json,refusal-fallback.json,extensions} /srv/lanes/writer-agent/`, add
   `models.json` the same way when you use a gateway, and leave `AGENTS.md` and `skills/` out. Ours also links omo's
   other files there, such as `bin/` and `bundled-bun/`.
5. Make the style environment: `python3 -m venv /root/venv-style`, then
   `/root/venv-style/bin/pip install spacy==3.8.21 pytest` and
   `/root/venv-style/bin/python -m spacy download en_core_web_sm`.
6. Make the render environment, which the tool's README,
   [`hosts/aws2/srv/lanes/tools/README.md`](hosts/aws2/srv/lanes/tools/README.md), doesn't cover. Run
   `python3 -m venv /srv/lanes/venv-render`, then
   `/srv/lanes/venv-render/bin/pip install playwright==1.66.0 markdown-it-py==4.3.0 mdit-py-plugins==0.7.0 pygments==2.21.0`
   and `PLAYWRIGHT_BROWSERS_PATH=/srv/lanes/venv-render/ms-playwright /srv/lanes/venv-render/bin/playwright install --with-deps chromium`.
   The last flag also installs the system libraries that Chromium needs. The tool's `vendor/` folder isn't in this
   repository. Fill `/srv/lanes/tools/vendor/` with `github-markdown-light.css` and `github-markdown-dark.css` from the
   github-markdown-css project, and put the Octicons `alert-16.svg`, `info-16.svg`, `light-bulb-16.svg`,
   `link-16.svg`, `report-16.svg` and `stop-16.svg` in `vendor/octicons/`. Put the Noto Sans, Noto Color Emoji and
   Liberation Mono fonts in `vendor/fonts/`, and add a `vendor/fonts.conf` that includes `/etc/fonts/fonts.conf` and
   adds that `fonts/` folder. `render_md.py --selftest` passes once `vendor/` holds these files.
7. Give the runner its own SSH key, `ssh-keygen -t ed25519 -f /root/.ssh/lanes_ed25519`, and authorize it on the lab
   host, the bare-metal hosts and the lab dom0s.
   [`hosts/aws2/root/.ssh/config.example`](hosts/aws2/root/.ssh/config.example) has the aliases the lanes use. Its
   `dom0` entry needs the same unpublished proxy as the workstation's.
8. With a gateway, put `tools/gw_mux_client.ts` in `/srv/lanes/tools/` and
   `hosts/aws2/etc/systemd/system/gw-mux-client.service` in `/etc/systemd/system/`. The unit's `ExecStart` names our
   copy of bun, `/root/.omo/agent/bundled-bun/<hash>/bun`. Change it to yours, then run `systemctl daemon-reload` and
   `systemctl enable --now gw-mux-client`. The client listens on `127.0.0.1:4002` and forwards over four reverse
   tunnels, which the workstation opens with `tools/gw_mux_tunnels.sh aws2`.

### 5. The bare-metal hosts (optional)

Install Qubes OS 4.3.2 with root SSH into dom0. [`tools/cloud/deploy-image.sh`](tools/cloud/deploy-image.sh) and
[`tools/cloud/HOST.md`](tools/cloud/HOST.md) are reference examples, not installers: they record how we set up our OVH
servers. Lanes share these hosts through lock files in `/root/e2e/`. They take `flock /root/e2e/LOCK` for changes to
all of dom0 and `LOCK.display` for the screen, log every dom0 package swap in `SWAP.log`, and keep their files in
`/root/e2e/<lane>/`, as `completion-2026-12-12/BRIEF.md` describes.

## Start it and check that it works

Start omo in `~/sec`. In the session, start each monitor named below from an eval cell with
`tool.monitor({ description, command, filter, persistent: true })`, taking its entry from
[`omo/omo-always-on.json`](omo/omo-always-on.json). Change our paths and host names in its command as you did in the
tools. A waiter exits when it reports something: handle the report, then start the same waiter again.

These loops are the core of the setup. The first column gives the start of each entry's description in that file:

| Entry | What it runs |
|---|---|
| "Lane finished" | `lane_status.sh` |
| "Remote lane exited without STATUS" | `lane_exit_watch.sh` |
| "Rework and post pipeline" | `resubmit_apply_loop.sh` |
| "Docs loop" | `docs_loop.sh` |
| "Memory guard" | `memguard.sh`, for the workstation |
| "aws2 memory guard" | a memory check of the lane runner |
| "Disk watcher" | a disk check of each host. Change its host list to yours |
| "Model path health" | `model_path_watch.sh` |
| "Writer gate" | `fable_gate.sh` |
| "Writer guard" | `writer_gemini_guard.sh` |
| "GitHub snapshot" | `gh_snapshot_loop.sh` |
| "Upstream freshness" | `refresh_repos.sh` on the lab host |
| "Working-data mirror" | `work_sync.py` |
| "ops_sync + Radicle mirrors" | `ops_sync.py`, then the Radicle mirrors. Without Radicle, keep only the `python3 ops_sync.py` part |

Start the GitHub watcher too, the waiter that runs `watch_qubes.py`. Start the other waiters and loops only for what
you have set up:

| Start | When you have |
|---|---|
| the Matrix waiter, "Matrix digest" and "Steer fallback", which watches the forum as well | a Matrix room |
| the forum waiter, which runs `forum_watch.py` | a forum thread |
| the mail watcher, which runs `watch_mail.py` | the Proton bridge |
| "GW-MUX server" and "GW-MUX tunnels" | a model gateway |
| "Egress watcher", which runs `egress_allow.py` | a workstation whose public address changes, for example behind a VPN |
| "Submissions page" | a tracker page that lists every issue and pull request you open |
| "User's own GitHub posts" | posts you make by hand on GitHub, which it logs for the agents to read before they answer |
| "Encrypted transcripts backup" and "Radicle seed boost" | a backup passphrase and Radicle |

The "GW-MUX server" entry runs `$(command -v bun)`, so bun must be on the PATH, for example omo's copy in
`~/.omo/agent/bundled-bun/<hash>/`. The "Egress watcher" needs every key of `templates/home/sec/ledger/egress.conf.example`.

Skip the entries that belong to our own run. One is the one-shot launch dated 15 Dec. Four are queue loops,
"Findings queue", "Security writers and owed replies", "Rework v3" and "Docs rewrite wave successors", whose queue files list our lanes. Skip the
"Hold watcher" (`hold_new_submissions.sh`) and the section `paused_while_lanes4_down`, which is for a second runner we
retired. The entries of `scheduled_prompts_utc` were one-off dates in our run, so skip them too.

Then check each part:

1. With a gateway, `curl -s http://127.0.0.1:4002/_mux/stats` on the lane runner answers with the tunnel counters.
2. Start a first lane from a smoke brief. Copy
   [`tools/examples/REMOTE-SMOKE-20261214.prompt.md`](tools/examples/REMOTE-SMOKE-20261214.prompt.md), replace its
   lane name `REMOTE-SMOKE-20261214` with yours, for example `SMOKE-1`, and save the edited copy as `smoke.md`. Then
   run `bash ~/sec/ledger/remote_lane.sh SMOKE-1 <your-model> high smoke.md`, with a model name your accounts offer in
   the form `provider/model`. Within a few minutes `/srv/qubes-lab/runs/completion-20261212/SMOKE-1/STATUS` on the lab
   host reads `done`, and the lane-status monitor prints `LANE-STATUS SMOKE-1 done`. Three more briefs in
   [`tools/examples/`](tools/examples/) check the rest the same way. `RPC-SMOKE-20261214.prompt.md` checks that a
   monitor can wake a lane, and `DRIVER-SMOKE-20261215.prompt.md` checks the lane driver.
   `CHAIN-SMOKE-20261214.prompt.md` checks a lane with its verifier, and you start it with
   `bash ~/sec/ledger/remote_chain.sh LANE MODEL THINKING VERIFIER_MODEL VERIFIER_THINKING PROMPT_FILE`.
3. On the lane runner, `/srv/lanes/tools/render_md.py --selftest` passes once its `vendor/` folder is filled. So does
   `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind comment --repo QubesOS/qubes-issues note.md`
   on a short text of yours.
4. On the workstation, `python3 /tmp/opencode/completion-20261212/ops_sync.py --check` stages this folder on the lab
   host and scans it with `public_scan.py`. It prints `scanned ... text files under ops/ ...: 0 hits`, then resets
   without pushing. The same command without `--check` pushes. Both need the address list and the host name check of
   lab host step 7, an address in `~/.ssh/config`, the private-correspondents list and `~/.omo/agent/models.json`.

## What this repository leaves out

Secrets are left out: API keys, tokens, SSH keys, the commit-signing key and the mail bridge login. Ours are in the
encrypted bundle [`secrets/resume-secrets.tar.gpg`](secrets/), which only we can open. You make yours from the
templates.

Identifying details are replaced by placeholders in every file of this folder: host addresses, cloud instance and
account IDs, private server names, e-mail addresses other than public project and list addresses, and cost figures.
You will see `<host-ip>`, `<public-ip>`, `<email>`, `<cost>`, `<aws-instance-id>`, `<ovh-server>` and
`<third-party server>`. [`tools/public_scan.py`](tools/public_scan.py) scans the whole folder before every push, and
`ops_sync.py` refuses to push on any finding.

Private material is left out. That covers the transcripts of the agent sessions, which are kept in encrypted backups,
and private mail with everything quoted from it. It also covers the raw messages of the user, the state of the work in
progress, and cost and account notes.

About a thousand single-item briefs are left out: the work orders for one finding, pull request or reply each. Their
templates are here. The briefs themselves quote maintainers' threads and mail item by item, and what the lanes
produced is mirrored in `work/`.

Two of our own scripts are left out: the SSH proxies to the lab dom0s, `/srv/qubes-lab/vm/mux/proxy.sh` on the lab host
and `/srv/e2e/scripts/dom0-ssh-proxy.sh` on the extra KVM hosts.

Third-party software is left out: omo itself, the model gateway, and the render tool's vendored stylesheets, icons and
fonts.

Written with AI assistance: Claude Opus 5.5 wrote this guide on 17 Dec 2026 from the files in ops/ and revised it on 18 Dec after Gemini 4 Neon reviewed it against them.
