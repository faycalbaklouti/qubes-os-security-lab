# Existing-issue fix lanes (12 Dec)

Why: marmarek on qubes-devel (msg06016): "Please priority existing issues (things users reported as practical problems) over issues you (or your agent) find by code analysis. Ofc this criteria does not apply to security issues if you find any." ben (msg06014): fix PRs that were already reviewed before opening new ones, and open a PR with every issue.

Each lane owns one component area and delivers at most 2 fully proven fixes for issues users already reported. Quality over count: zero fixes with an honest triage note is a valid result.

Skills: `qubes-code-quality` for the fix and `qubes-description-quality` for the PR text and any issue edit; run C8 and D6 before queueing.
Read `references/repos/<repo>.md` before the first edit, and run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` with `--kind pr-body`, `commit-msg` and `shape` before queueing; no FAIL may remain.

## 1. Pick issues
- List open QubesOS/qubes-issues issues in your area with the GitHub API (token `/home/user/ghub`, read-only GETs; issue search: `repo:QubesOS/qubes-issues is:issue is:open label:"C: <component>"`). Prefer type Bug, `P: critical`, `P: major`, `P: default`, `help wanted`, `affects-4.3`, and reports with clear steps.
- Skip: assigned issues; issues with an open PR or a cross-referenced commit (read the timeline: `GET /repos/QubesOS/qubes-issues/issues/N/timeline`); a comment in the last 30 days saying someone works on it; umbrella, wishlist or design-decision issues; R4.1/R4.2-only issues; anything already fixed on the repo's `main` or `release4.3`.
- Never take an issue we opened ourselves (author `faycalbaklouti`), and check our open PRs so you don't duplicate them.
- Claim before you start: append `QubesOS/qubes-issues#N <LANE> <utc-time>` to `aws:/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt` under `flock` (`flock /srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.lock -c '...'`). If the issue is already listed there, pick another.
- Write `triage.md` in your lane dir: one line per candidate (doable / being worked on / skip / obsolete, with the reason).

## 2. Reproduce, fix, prove
- Reproduce on a real Qubes OS 4.3.2 system before writing code (your private lab below; bare metal only when the bug needs real hardware or a real display, and then under the host's `/root/e2e/LOCK` / `LOCK.display`). Could not reproduce: record the trace in `triage.md` and move on. A short reply on the issue with a reproduction result can be queued only if it clearly helps the maintainers.
- Smallest idiomatic fix in the repo's style, with unit tests where the repo has them; black/pylint/shellcheck as the repo uses them. Commit author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`; leave the commit unsigned (the judge signs with C639016166787AC6). One problem per PR, no unrelated churn.
- Build the package the way it ships (RPM or deb, on `aws2` or your lab host, never locally), install it in the lab, and run the user's scenario before and after, plus normal-use regression checks. Follow PROOF-RULES.md "Three-arm proof and regression list": the test fails on the baseline, passes with the fix and fails again with the fix reverted, and the proof lists the behaviour that must keep working with its check. GUI-visible bugs need full-screen screenshots (QMP `screendump` of the lab framebuffer, checked by eye) and a WebM video only if a sequence matters (`MEDIA-STUDY.md`).
- Publish the proof with `python3 /tmp/opencode/completion-20261212/publish_and_push.py` (PROOF-RULES.md step 5b). Say in the proof that KSM is on at L0.
- Queue one manifest per fix in `aws:/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/` (read the README there): kind `new-pr`, the existing issue number, branch/bundle path, planned title ending `[bug:low]` or `[bug:mid]` (`[sec:...]` only with a demonstrated security impact), and a planned body in plain prose: what the user hit, the fix, the before/after lines visible, the decisive trace lines folded with the full logs on the proof page, untested scope, proof link, `Fixes QubesOS/qubes-issues#N`, and the one-sentence `Written with AI assistance: <what the AI did and what was checked by hand>.` (on a PR also naming the models that wrote the code and the text and those that reviewed them, taken from the judged per-step table on the proof page; user, 16 Dec: "it's still useful to say which models on the PRs") last (the proof page lists the model for each step); tests in their own commits, never in the fix commit.
- Never post on GitHub, mailing lists or Matrix yourself.

## 3. Private nested lab (no lock contention)
Each lane boots its own Qubes OS 4.3.2 lab from the shared base image on its assigned host (`aws3`, `aws4` or `e2e1`; ssh with `-o BatchMode=yes -o ControlMaster=no -o ControlPath=none`). Read `/srv/e2e/README.md`, `/srv/e2e/scripts/boot-lab.sh` and `/srv/e2e/scripts/unlock-lab.sh` on that host first.

```
LAB=<your lab name, lowercase, unique>   # e.g. if3
DIR=/srv/e2e/$LAB; VM=$DIR/vm; mkdir -p $VM
qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
LAB_SMP=6 LAB_MEM=14336 /srv/e2e/scripts/boot-lab.sh $LAB          # auto-unlocks LUKS, waits for an hvc1 root shell
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd" 60
dom0_ssh() { ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i /srv/e2e/lab1/vm/mux/id_ed25519 -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock" root@dom0 "$@"; }
# after `systemctl reboot` in dom0: /srv/e2e/scripts/unlock-lab.sh $LAB ; screenshots: /srv/e2e/scripts/qmp.py $LAB screendump <file>
```
- Disable autostart of qubes you don't need to save memory. Record `cat /proc/sys/kernel/random/boot_id` and `hostname` in every log.
- The base image is a plain 4.3.2 install; check package versions with `rpm -q` and record them. Update test qubes only if the bug needs it.
- When done: `kill $(cat $VM/qemu.pid)`, then `rm -rf $DIR`. Never touch other labs (`lab1`, `lab2`, `lab3`, other lanes' dirs) or the outer `qubes-lab1` VM.

## 4. Final message
Triage table (issue, decision, reason), the fixes with before/after lines, proof permalinks, queue manifest paths, and confirmation that the lab is destroyed.
