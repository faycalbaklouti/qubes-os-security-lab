#!/usr/bin/env python3
"""Refresh ops/ and skills/ in the public tracker so work can resume from the repository alone.

Usage: python3 ops_sync.py [--dry-run]
Copies the current rules (AGENTS.md files), skills, orchestration notes, a regenerated STATUS.md and the
tools into the tracker, scrubs host addresses and other lab identifiers, and pushes through gate_push.py
under the tracker lock. Secrets are never copied: credential files, keys, state files with tokens and
anything matching the scrubbers stays out, and gate_push.py scans every push for the exact secret values.
"""
import fcntl
import io
import glob
import os
import re
import subprocess
import sys
import tarfile
import time

HOME = '/home/user'
ORCH = '/tmp/opencode/completion-20261212'
TRACKER_LOCK = os.path.join(ORCH, '.tracker.lock')
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
RUNS = '/srv/qubes-lab/runs/completion-20261212'
TRK = '/srv/qubes-lab/tracker'
STAGE = f'{RUNS}/ops-stage'

FILES = {  # local path -> repo path
    f'{HOME}/.config/opencode/AGENTS.md': 'ops/agents/global-AGENTS.md',
    f'{HOME}/AGENTS.md': 'ops/agents/workspace-AGENTS.md',
    f'{HOME}/.config/opencode/skills/clear-human-communication/SKILL.md': 'skills/clear-human-communication/SKILL.md',
    f'{HOME}/.config/opencode/skills/qubes-maintainer-review/SKILL.md': 'skills/qubes-maintainer-review/SKILL.md',
    f'{HOME}/.omo/agent/skills/qubes-code-quality/SKILL.md': 'skills/qubes-code-quality/SKILL.md',
    f'{HOME}/.omo/agent/skills/qubes-code-quality/references/repos.md': 'skills/qubes-code-quality/references/repos.md',
    f'{HOME}/.omo/agent/skills/qubes-description-quality/SKILL.md': 'skills/qubes-description-quality/SKILL.md',
    f'{HOME}/.omo/agent/skills/qubes-description-quality/references/examples.md': 'skills/qubes-description-quality/references/examples.md',
    f'{HOME}/.omo/agent/skills/qubes-description-quality/references/templates.md': 'skills/qubes-description-quality/references/templates.md',
    f'{HOME}/.omo/omo.jsonc': 'ops/omo/omo.jsonc',
    f'{ORCH}/ops/RESUME.md': 'ops/RESUME.md',
    f'{ORCH}/ops/radicle.md': 'ops/radicle.md',
    f'{ORCH}/BRIEF.md': 'ops/completion-2026-12-12/BRIEF.md',
    f'{ORCH}/KIT-RULES.md': 'ops/completion-2026-12-12/KIT-RULES.md',
    f'{ORCH}/PROOF-RULES.md': 'ops/completion-2026-12-12/PROOF-RULES.md',
    f'{ORCH}/GX-SHARED.md': 'ops/completion-2026-12-12/GX-SHARED.md',
    f'{ORCH}/CLARITY-RULES.md': 'ops/completion-2026-12-12/CLARITY-RULES.md',
    f'{ORCH}/EXP-RULES.md': 'ops/completion-2026-12-12/EXP-RULES.md',
    f'{ORCH}/ACTIONS.md': 'ops/completion-2026-12-12/ACTIONS.md',
    f'{ORCH}/TRACKER-CORRECTIONS-PENDING.md': 'ops/completion-2026-12-12/TRACKER-CORRECTIONS-PENDING.md',
    f'{ORCH}/ORCH-NOTES.md': 'ops/completion-2026-12-12/ORCH-NOTES.md',
    f'{ORCH}/PX0/PLAN.md': 'ops/completion-2026-12-12/PX0-PLAN.md',
    f'{ORCH}/gate_push.py': 'ops/tools/gate_push.py',
    f'{ORCH}/publish_proof.py': 'ops/tools/publish_proof.py',
    f'{ORCH}/publish_and_push.py': 'ops/tools/publish_and_push.py',
    f'{ORCH}/add_traces.py': 'ops/tools/add_traces.py',
    f'{ORCH}/gh_attach.py': 'ops/tools/gh_attach.py',
    f'{ORCH}/matrix/matrix_bot.py': 'ops/tools/matrix/matrix_bot.py',
    f'{ORCH}/matrix/matrix_md.py': 'ops/tools/matrix/matrix_md.py',
    f'{ORCH}/K4sub/submit_k4.py': 'ops/tools/examples/submit_issue_pr_signed.py',
    f'{ORCH}/matrix/forum-state.json': 'ops/completion-2026-12-12/forum-state.json',
    f'{ORCH}/matrix/matrix-state.json': 'ops/completion-2026-12-12/matrix-state.json',
    f'{ORCH}/automations.json': 'ops/completion-2026-12-12/automations.json',
    f'{ORCH}/matrix/forum_watch.py': 'ops/tools/matrix/forum_watch.py',
    f'{ORCH}/matrix/LANES.md': 'ops/completion-2026-12-12/matrix-LANES.md',
    f'{ORCH}/matrix/LEADS.md': 'ops/completion-2026-12-12/matrix-LEADS.md',
    f'{ORCH}/MEDIA-STUDY.md': 'ops/completion-2026-12-12/MEDIA-STUDY.md',
    f'{ORCH}/log_action.sh': 'ops/tools/log_action.sh',
    f'{ORCH}/refresh_repos.sh': 'ops/tools/refresh_repos.sh',
    f'{HOME}/sec/ledger/remote_lane.sh': 'ops/tools/remote_lane.sh',
    f'{HOME}/sec/ledger/run_lane.sh': 'ops/tools/run_lane.sh',
    f'{HOME}/sec/ledger/memguard.sh': 'ops/tools/memguard.sh',
    f'{HOME}/sec/ledger/lane_status.sh': 'ops/tools/lane_status.sh',
    f'{HOME}/sec/ledger/jq_watch.sh': 'ops/tools/jq_watch.sh',
    f'{HOME}/sec/ledger/jq_ready.py': 'ops/tools/jq_ready.py',
    f'{HOME}/sec/ledger/refresh_submissions_job.py': 'ops/tools/refresh_submissions_job.py',
    f'{HOME}/sec/ledger/run_chain.sh': 'ops/tools/run_chain.sh',
    f'{HOME}/sec/ledger/launch_wave.mjs': 'ops/tools/launch_wave.mjs',
    f'{HOME}/sec/ledger/run_lane_rpc.py': 'ops/tools/run_lane_rpc.py',
    f'{HOME}/sec/ledger/fable_gate.sh': 'ops/tools/fable_gate.sh',
    f'{HOME}/sec/ledger/radicle/sync-tracker.sh': 'ops/tools/radicle/sync-tracker.sh',
    f'{HOME}/sec/ledger/radicle/sync-lfs.sh': 'ops/tools/radicle/sync-lfs.sh',
    f'{HOME}/sec/ledger/radicle/sync-backups.sh': 'ops/tools/radicle/sync-backups.sh',
    f'{HOME}/sec/ledger/radicle/sync-perf-review.sh': 'ops/tools/radicle/sync-perf-review.sh',
    f'{HOME}/sec/ledger/run_lane2.sh': 'ops/tools/run_lane2.sh',
    f'{HOME}/sec/ledger/briefs/SEC-WRITER.template.md': 'ops/tools/SEC-WRITER.template.md',
    f'{HOME}/sec/ledger/resume_when_idle.sh': 'ops/tools/resume_when_idle.sh',
    f'{HOME}/sec/ledger/lane_stop.sh': 'ops/tools/lane_stop.sh',
    f'{HOME}/sec/ledger/briefs/XFAM-REVIEW.template.md': 'ops/tools/XFAM-REVIEW.template.md',
    f'{HOME}/sec/ledger/lane_queue.py': 'ops/tools/lane_queue.py',
    f'{HOME}/sec/ledger/gh_snapshot.py': 'ops/tools/gh_snapshot.py',
    f'{HOME}/sec/ledger/gh_snapshot_loop.sh': 'ops/tools/gh_snapshot_loop.sh',
    f'{HOME}/sec/ledger/writer_gemini_guard.sh': 'ops/tools/writer_gemini_guard.sh',
    f'{HOME}/sec/ledger/writer_gemini_guard.py': 'ops/tools/writer_gemini_guard.py',
    f'{HOME}/sec/ledger/resubmit_apply.py': 'ops/tools/resubmit_apply.py',
    f'{HOME}/sec/ledger/test_resubmit_apply.py': 'ops/tools/test_resubmit_apply.py',
    f'{HOME}/sec/ledger/prejudge_launcher.py': 'ops/tools/prejudge_launcher.py',
    f'{HOME}/sec/ledger/resubmit_apply_loop.sh': 'ops/tools/resubmit_apply_loop.sh',
    f'{HOME}/sec/ledger/proof_step.py': 'ops/tools/proof_step.py',
    f'{HOME}/sec/ledger/test_proof_step.py': 'ops/tools/test_proof_step.py',
    f'{HOME}/sec/ledger/gemini_text_check.py': 'ops/tools/gemini_text_check.py',
    f'{HOME}/sec/ledger/model_path_watch.sh': 'ops/tools/model_path_watch.sh',
    f'{HOME}/sec/ledger/gw_mux_server.ts': 'ops/tools/gw_mux_server.ts',
    f'{HOME}/sec/ledger/gw_mux_client.ts': 'ops/tools/gw_mux_client.ts',
    f'{HOME}/sec/ledger/gw_mux.test.ts': 'ops/tools/gw_mux.test.ts',
    f'{HOME}/sec/ledger/gw_mux_tunnels.sh': 'ops/tools/gw_mux_tunnels.sh',
    f'{HOME}/sec/ledger/lane_host.sh': 'ops/tools/lane_host.sh',
    f'{HOME}/sec/ledger/lane_hosts.map': 'ops/state/lane_hosts.map',
    f'{HOME}/sec/ledger/lanes4-paused-monitors.json': 'ops/state/lanes4-paused-monitors.json',
    f'{HOME}/sec/ledger/hold_marta_repos.sh': 'ops/tools/hold_marta_repos.sh',
    f'{HOME}/sec/ledger/egress_allow.py': 'ops/tools/egress_allow.py',
    f'{HOME}/sec/ledger/models_step.py': 'ops/tools/models_step.py',
    f'{HOME}/sec/ledger/links_step.py': 'ops/tools/links_step.py',
    f'{HOME}/sec/ledger/test_links_step.py': 'ops/tools/test_links_step.py',
    f'{HOME}/sec/ledger/test_models_step.py': 'ops/tools/test_models_step.py',
    f'{HOME}/sec/ledger/holds_step.py': 'ops/tools/holds_step.py',
    f'{HOME}/sec/ledger/briefs/PRIORITY.template.md': 'ops/tools/PRIORITY.template.md',
    f'{HOME}/sec/ledger/rework-v3-exceptions.json': 'ops/state/rework-v3-exceptions.json',
    f'{HOME}/sec/ledger/test_holds_step.py': 'ops/tools/test_holds_step.py',
    f'{HOME}/sec/ledger/test_prejudge_launcher.py': 'ops/tools/test_prejudge_launcher.py',
    f'{HOME}/sec/ledger/restore_lanes4_transcripts.py': 'ops/tools/restore_lanes4_transcripts.py',
    f'{HOME}/sec/ledger/rework_v3_gates.py': 'ops/tools/rework_v3_gates.py',
    f'{HOME}/sec/ledger/open-prs-20261216.json': 'ops/state/open-prs-20261216.json',
    f'{HOME}/sec/ledger/rework-v3.queue': 'ops/state/rework-v3.queue',
    f'{HOME}/sec/ledger/WRITER-CARD.md': 'ops/tools/WRITER-CARD.md',
    f'{HOME}/sec/ledger/prose_writer.py': 'ops/tools/prose_writer.py',
    f'{HOME}/sec/ledger/hold_new_submissions.sh': 'ops/tools/hold_new_submissions.sh',
    f'{HOME}/sec/ledger/watch_manual_github.py': 'ops/tools/watch_manual_github.py',
    f'{HOME}/sec/ledger/manual_github_state.json': 'ops/state/manual_github_state.json',
    f'{HOME}/sec/ledger/style_check_remote.sh': 'ops/tools/style_check_remote.sh',
    f'{HOME}/sec/ledger/watch_opencode_session.py': 'ops/tools/watch_opencode_session.py',
    f'{HOME}/sec/ledger/post_apply.py': 'ops/tools/post_apply.py',
    f'{HOME}/sec/ledger/test_post_apply.py': 'ops/tools/test_post_apply.py',
    f'{HOME}/sec/ledger/briefs/POST-PREJUDGE.template.md': 'ops/tools/POST-PREJUDGE.template.md',
    f'{HOME}/sec/ledger/docs_publish.py': 'ops/tools/docs_publish.py',
    f'{HOME}/sec/ledger/test_docs_publish.py': 'ops/tools/test_docs_publish.py',
    f'{HOME}/sec/ledger/docs_loop.sh': 'ops/tools/docs_loop.sh',
    f'{HOME}/sec/ledger/work_sync.py': 'ops/tools/work_sync.py',
    f'{HOME}/sec/ledger/hold_new_target_items.py': 'ops/tools/hold_new_target_items.py',
    f'{HOME}/sec/ledger/docs.queue': 'ops/state/docs.queue',
    f'{HOME}/sec/ledger/findings.queue': 'ops/state/findings.queue',
    f'{HOME}/sec/ledger/briefs/FINDINGS-PAGE.template.md': 'ops/tools/FINDINGS-PAGE.template.md',
    f'{HOME}/sec/ledger/briefs/DOCS-FABLE.template.md': 'ops/tools/DOCS-FABLE.template.md',
    f'{HOME}/sec/ledger/briefs/DOCS-REFRESH.template.md': 'ops/tools/DOCS-REFRESH.template.md',
    f'{HOME}/sec/ledger/rework-v3-issues.queue': 'ops/state/rework-v3-issues.queue',
    f'{HOME}/sec/ledger/security-writers.queue': 'ops/state/security-writers.queue',
    f'{HOME}/sec/ledger/briefs/RESUBMIT-CODE.template.md': 'ops/tools/RESUBMIT-CODE.template.md',
    f'{HOME}/sec/ledger/briefs/RESUBMIT-V3-ISSUES.template.md': 'ops/tools/RESUBMIT-V3-ISSUES.template.md',
    f'{HOME}/sec/ledger/rework_v3_check.py': 'ops/tools/rework_v3_check.py',
    f'{HOME}/sec/ledger/open-issues-20261216.json': 'ops/state/open-issues-20261216.json',
    f'{HOME}/sec/ledger/briefs/TIGHTEN-COMMENTS.prompt.md': 'ops/tools/TIGHTEN-COMMENTS.prompt.md',
    f'{HOME}/sec/ledger/briefs/RESUBMIT-PREJUDGE.template.md': 'ops/tools/RESUBMIT-PREJUDGE.template.md',
    f'{HOME}/sec/ledger/run_chain2.sh': 'ops/tools/run_chain2.sh',
    f'{HOME}/sec/ledger/remote_resume.sh': 'ops/tools/remote_resume.sh',
    f'{HOME}/sec/ledger/lane_idle.sh': 'ops/tools/lane_idle.sh',
    f'{HOME}/sec/ledger/lab-capacity.sh': 'ops/tools/lab-capacity.sh',
    f'{HOME}/sec/ledger/style_collect.py': 'ops/tools/style_collect.py',
    f'{HOME}/sec/ledger/style_gate.py': 'ops/tools/style_gate.py',
    f'{HOME}/sec/ledger/council.py': 'ops/tools/council.py',
    f'{HOME}/.omo/agent/skills/qubes-submission-council/SKILL.md': 'skills/qubes-submission-council/SKILL.md',
    f'{HOME}/sec/ledger/briefs/STYLE-LANE.template.md': 'ops/tools/STYLE-LANE.template.md',
    f'{HOME}/sec/ledger/briefs/STYLE-SYNTH.prompt.md': 'ops/tools/STYLE-SYNTH.prompt.md',
    f'{HOME}/sec/ledger/briefs/STYLE-REVIEW.prompt.md': 'ops/tools/STYLE-REVIEW.prompt.md',
    f'{HOME}/sec/ledger/lane_exit_watch.sh': 'ops/tools/lane_exit_watch.sh',
    f'{HOME}/sec/ledger/resume-priority.globs': 'ops/tools/resume-priority.globs',
    f'{HOME}/sec/ledger/briefs/GENERIC-RESUME.md': 'ops/tools/GENERIC-RESUME.md',
    f'{HOME}/sec/ledger/remote_chain.sh': 'ops/tools/remote_chain.sh',
    f'{HOME}/sec/ledger/briefs/REMOTE-LANE-HEADER.md': 'ops/tools/REMOTE-LANE-HEADER.md',
    f'{HOME}/sec/ledger/briefs/REMOTE-VERIFY-TEMPLATE.md': 'ops/tools/REMOTE-VERIFY-TEMPLATE.md',
    f'{ORCH}/ops_sync.py': 'ops/tools/ops_sync.py',
    f'{ORCH}/backup_transcripts.py': 'ops/tools/backup_transcripts.py',
    f'{ORCH}/K2sub/submit_k2.py': 'ops/tools/examples/submit_issue_pr_comment.py',
    f'{ORCH}/traces-specs/pdf67.json': 'ops/tools/examples/traces-spec-pr.json',
    f'{ORCH}/traces-specs/c1962.json': 'ops/tools/examples/traces-spec-comment.json',
    f'{ORCH}/mail/send_reply.py': 'ops/tools/mail/send_reply.py',
    f'{HOME}/perf2/mail/hsend.py': 'ops/tools/mail/hsend.py',
    f'{HOME}/perf2/mail/hydroxide-serve.sh': 'ops/tools/mail/hydroxide-serve.sh',
    f'{HOME}/perf2/mail/hydroxide-restore.sh': 'ops/tools/mail/hydroxide-restore.sh',
    f'{HOME}/perf2/mail/nntp-stat.py': 'ops/tools/mail/nntp-stat.py',
    f'{HOME}/perf2/mail/lore-wait.py': 'ops/tools/mail/lore-wait.py',
    f'{HOME}/perf2/bm/cloud.py': 'ops/tools/cloud/cloud.py',
    f'{HOME}/perf2/bm/ovh_order.py': 'ops/tools/cloud/ovh_order.py',
    f'{HOME}/perf2/bm/ovh_ded.py': 'ops/tools/cloud/ovh_ded.py',
    f'{HOME}/perf2/bm/ovh_fw.py': 'ops/tools/cloud/ovh_fw.py',
    f'{HOME}/perf2/bm/ovh_delivery_wait.py': 'ops/tools/cloud/ovh_delivery_wait.py',
    f'{HOME}/perf2/bm/deploy-image.sh': 'ops/tools/cloud/deploy-image.sh',
    f'{HOME}/perf2/bm/HOST.md': 'ops/tools/cloud/HOST.md',
    f'{HOME}/.venvs/awsops/awsops.py': 'ops/tools/cloud/awsops.py',
    f'{HOME}/.venvs/awsops/awsinv.py': 'ops/tools/cloud/awsinv.py',
    f'{HOME}/.venvs/curl-cffi/fetch.py': 'ops/tools/curl_cffi_fetch.py',
    f'{HOME}/sec/PROSE-GUIDE.md': 'ops/prose/PROSE-GUIDE.md',
    f'{HOME}/sec/prose-research/prose-research-oss-policies.md': 'ops/prose/prose-research/prose-research-oss-policies.md',
    f'{HOME}/sec/prose-research/prose-research-style-programs.md': 'ops/prose/prose-research/prose-research-style-programs.md',
    f'{HOME}/sec/prose-research/prose-research-llm-methods.md': 'ops/prose/prose-research/prose-research-llm-methods.md',
    f'{HOME}/sec/watch_qubes.py': 'ops/tools/watchers/watch_qubes.py',
    f'{HOME}/sec/watch_mail.py': 'ops/tools/watchers/watch_mail.py',
    f'{ORCH}/ops/omo-always-on.json': 'ops/omo/omo-always-on.json',
    f'{HOME}/.omo/agent/extensions/refusal-fallback.ts': 'ops/omo/extensions/refusal-fallback.ts',
    f'{HOME}/.omo/agent/refusal-fallback.json': 'ops/omo/refusal-fallback.json',
    f'{HOME}/.omo/agent/settings.json': 'ops/omo/settings.json',
    f'{HOME}/sec/ledger/refusal-fallback-qa/refusal-sim.ts': 'ops/omo/tests/refusal-sim.ts',
}
# Files whose live copy is on the lab host, where judges and the orchestrator edit them.
LIVE_ON_AWS = {
    '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/README.md': 'ops/completion-2026-12-12/JUDGE-QUEUE-README.md',
}
for _skill in ('qubes-code-quality', 'qubes-description-quality'):
    _root = f'{HOME}/.omo/agent/skills/{_skill}'
    for _dir, _subdirs, _names in os.walk(_root):
        _subdirs[:] = [d for d in _subdirs if d not in ('__pycache__', '.pytest_cache')]
        for _name in _names:
            _path = os.path.join(_dir, _name)
            FILES.setdefault(_path, 'skills/' + os.path.relpath(_path, f'{HOME}/.omo/agent/skills'))
SSH_HOSTS = ('aws', 'aws2', 'aws3', 'aws4', 'dom0-raw', 'perf2bm', 'perf3bm', 'e2e1', 'e2e1-dom0', 'e2e1-lab3-dom0', 'e2e1-lab4-dom0')

SCRUB_RE = [
    (re.compile(r'\b(?:44\.255\.58\.149|16\.148\.201\.169|162\.19\.99\.30|63\.180\.9\.182|95\.173\.222\.2[34]|3\.81\.24\.164|54\.145\.69\.244|5\.222\.87\.173|54\.36\.174\.\d{1,3})\b'), '<host-ip>'),
    (re.compile(r'\b172\.31\.\d{1,3}\.\d{1,3}\b'), '<private-ip>'),
    (re.compile(r'\bip-172-(?:1[6-9]|2\d|3[01])-\d+-\d+\b'), '<lab-host>'),
    (re.compile(r'\bi-0[0-9a-f]{8,17}\b'), '<aws-instance-id>'),
    (re.compile(r'\bdisp4869\b'), '<local-dispvm>'),
    (re.compile(r'systemd\.machine_id=[0-9a-f]{32}'), 'systemd.machine_id=<machine-id>'),
    (re.compile(r'\bns3\d{6}\.ip-[\d-]+\.eu\b'), '<ovh-server>'),
    (re.compile(r'orderPassword=\w+'), 'orderPassword=<redacted>'),
    (re.compile(r'LUKS passphrase (see the boot script on the lab host)]+`'), 'LUKS passphrase (see the boot script on the lab host)'),
]


PASSFILE = os.path.join(ORCH, 'RESUME-PASSPHRASE.txt')


def secret_bundle():
    """Encrypted tarball of the credentials, keys and signing key needed to resume (gpg AES256, strong s2k)."""
    import glob
    if not os.path.exists(PASSFILE):
        return None
    files = [f'{HOME}/{n}' for n in ('aws', 'aws2', 'aws5', 'aws6', 'aws7', 'ghub', 'hetzner', 'ovh', 'ovh2', 'ovh3', 'ovh4', 'vultr', 'matrix-org-tok', '.proton', '.gitconfig')]
    files += [f'{HOME}/.config/hydroxide/{n}' for n in ('auth.json', 'bridge.pass', 'endpoint.txt')]
    files += [f'{HOME}/.config/qubes-style-denylist']
    files += [f'{HOME}/sec/ledger/egress.conf']  # lab firewall ids for egress_allow.py
    files += [f'{HOME}/.config/opencode/{n}' for n in ('opencode.json', 'cli.json', 'service.json')]
    files += sorted(p for p in glob.glob(f'{HOME}/.ssh/*') if os.path.isfile(p))
    files += sorted(p for p in glob.glob(f'{HOME}/.radicle-backup/**', recursive=True) if os.path.isfile(p))
    # verbatim user messages from before 9 Dec: only in the 8 Dec backup, so not regenerable from the transcript backups
    files += [f'{HOME}/sec/ledger/{n}' for n in ('past-user-messages-pre-1209.md', 'past-user-messages-pre-1209.jsonl',
                                                  'pre-1209-instructions-delta.md')]
    extra = {os.path.join(ORCH, 'RAD-PASSPHRASE.txt'): 'radicle/RAD-PASSPHRASE.txt'}
    files = [p for p in files if os.path.isfile(p)]
    gpg_sec = subprocess.run(['gpg', '--batch', '--armor', '--export-secret-keys', 'C639016166787AC6'],
                             capture_output=True, check=True).stdout
    gpg_pub = subprocess.run(['gpg', '--batch', '--armor', '--export', 'C639016166787AC6'],
                             capture_output=True, check=True).stdout
    trust = subprocess.run(['gpg', '--batch', '--export-ownertrust'], capture_output=True, check=True).stdout
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode='w') as tf:
        for p in files:
            tf.add(p, arcname='home/user/' + os.path.relpath(p, HOME))
        for p, arc in extra.items():
            if os.path.isfile(p):
                tf.add(p, arcname=arc)
        for name, data in (('gpg/C639016166787AC6.secret.asc', gpg_sec), ('gpg/C639016166787AC6.public.asc', gpg_pub),
                           ('gpg/ownertrust.txt', trust)):
            ti = tarfile.TarInfo(name)
            ti.size = len(data)
            ti.mtime = 0
            ti.mode = 0o600
            tf.addfile(ti, io.BytesIO(data))
    import hashlib
    digest = hashlib.sha256(raw.getvalue()).hexdigest()
    cache = os.path.join(ORCH, 'secrets-bundle')
    os.makedirs(cache, mode=0o700, exist_ok=True)
    last = os.path.join(cache, 'last.sha256')
    blob = os.path.join(cache, 'resume-secrets.tar.gpg')
    names = tarfile.open(fileobj=io.BytesIO(raw.getvalue())).getnames()
    if os.path.exists(last) and os.path.exists(blob) and open(last).read().strip() == digest:
        return open(blob, 'rb').read(), names
    enc = subprocess.run(['gpg', '--batch', '--yes', '--pinentry-mode', 'loopback', '--passphrase-file', PASSFILE,
                          '--symmetric', '--cipher-algo', 'AES256', '--s2k-mode', '3', '--s2k-count', '65011712',
                          '--s2k-digest-algo', 'SHA512', '--compress-algo', 'none', '-o', '-'],
                         input=raw.getvalue(), capture_output=True, check=True).stdout
    chk = subprocess.run(['gpg', '--batch', '--pinentry-mode', 'loopback', '--passphrase-file', PASSFILE, '--decrypt'],
                         input=enc, capture_output=True, check=True).stdout
    assert chk == raw.getvalue(), 'bundle round trip failed'
    open(blob, 'wb').write(enc)
    open(last, 'w').write(digest)
    return enc, names


SECRETS_README = """# Encrypted credentials for resuming the work

`resume-secrets.tar.gpg` holds the files a new workstation needs to continue: API credentials (AWS, GitHub, OVH,
Hetzner, Vultr), the Proton mail bridge login, SSH keys and `~/.ssh/config`, `~/.gitconfig`, and the commit-signing
GPG key with its owner trust. It is encrypted with GnuPG (AES-256, iterated and salted S2K, 65 M iterations) under a
long random passphrase. The passphrase is NOT in this repository; the owner keeps it.

Restore on a new machine:

    gpg --pinentry-mode loopback --decrypt ops/secrets/resume-secrets.tar.gpg > /tmp/resume.tar   # asks for the passphrase
    mkdir -p ~/restore && tar -xf /tmp/resume.tar -C ~/restore && shred -u /tmp/resume.tar
    cp -a ~/restore/home/user/. ~/          # credential files, ~/.ssh, ~/.config/hydroxide, ~/.gitconfig
    chmod 600 ~/aws ~/aws2 ~/ghub ~/ovh* ~/hetzner ~/vultr ~/matrix-org-tok ~/.proton ~/.ssh/*ed25519 ~/.ssh/perf3bm-push 2>/dev/null
    gpg --import ~/restore/gpg/C639016166787AC6.secret.asc && gpg --import-ownertrust < ~/restore/gpg/ownertrust.txt

Then follow `ops/RESUME.md`. The bundle is regenerated by `ops/tools/ops_sync.py` whenever it runs on the
workstation that has the passphrase.

Contents of the current bundle:

"""

def scrub(text):
    for rx, rep in SCRUB_RE:
        text = rx.sub(rep, text)
    return text


def ssh_example():
    out, keep = [], False
    for line in open(f'{HOME}/.ssh/config', encoding='utf-8'):
        if line.startswith('Host '):
            names = line.split()[1:]
            keep = any(n in SSH_HOSTS for n in names)
        if keep:
            if line.strip().startswith('HostName ') and not line.strip().endswith(' dom0'):
                line = re.sub(r'HostName\s+\S+', 'HostName <address: see ops/RESUME.md section 3>', line)
            out.append(line)
    return ('# Example ~/.ssh/config entries used by the audit (addresses removed).\n'
            '# Fill in HostName from the AWS/OVH APIs (ops/RESUME.md section 3).\n\n' + ''.join(out))


def status_md():
    script = r'''
import json, os, time
base = "/srv/qubes-lab/runs/completion-20261212"
rows = []
for d in sorted(os.listdir(base)):
    p = os.path.join(base, d)
    if not os.path.isdir(p) or d in ("ops-stage", "local-archive"):
        continue
    def _mt(fp):
        try:
            return os.lstat(fp).st_mtime
        except OSError:
            return 0
    mt = max((_mt(os.path.join(r, f)) for r, _, fs in os.walk(p) for f in fs[:200]), default=_mt(p))
    summ = os.path.join(p, "SUMMARY.md")
    first = ""
    if os.path.exists(summ):
        for line in open(summ, errors="replace"):
            line = line.strip().lstrip("#").strip()
            if line:
                first = line[:160].replace("|", "/")
                break
    st = ""
    for sf in ("status.json", "verdicts.json", "verdict.json", "results.json"):
        sp = os.path.join(p, sf)
        if os.path.exists(sp):
            st = sf
            break
    rows.append((d, time.strftime("%Y-%m-%d %H:%M", time.gmtime(mt)), "yes" if os.path.exists(summ) else "no", st, first))
print("| Lane dir | Last change (UTC) | SUMMARY.md | Status file | First line of SUMMARY.md |")
print("|---|---|---|---|---|")
for r in rows:
    print("| `%s` | %s | %s | %s | %s |" % r)
'''
    p = subprocess.run(AWS + ['python3 -'], input=script, capture_output=True, text=True, timeout=300)
    table = p.stdout if p.returncode == 0 else f'(could not list lane dirs: {p.stderr[-300:]})'
    notes = ''
    if os.path.exists(f'{ORCH}/ORCH-NOTES.md'):
        notes = open(f'{ORCH}/ORCH-NOTES.md', encoding='utf-8').read()
    body = (
            'Each lane works in `/srv/qubes-lab/runs/completion-20261212/<lane>/` on the main lab host and writes '
            '`SUMMARY.md` when it finishes. Lanes without a SUMMARY.md were still running (or stopped) at this time; '
            'read their newest files to see where they were.\n\n' + table +
            '\n\n## Orchestrator notes\n\n' + (notes or '(none)\n'))
    cache = os.path.join(ORCH, 'secrets-bundle', 'status-last.md')
    if os.path.exists(cache):
        prev = open(cache).read()
        if prev.split('\n', 1)[1] == body:
            return prev
    out = f'# Status of the 12 December completion pass (regenerated {time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime())})\n' + body
    os.makedirs(os.path.dirname(cache), mode=0o700, exist_ok=True)
    open(cache, 'w').write(out)
    return out


def main():
    dry = '--dry-run' in sys.argv
    buf = io.BytesIO()
    missing = []
    with tarfile.open(fileobj=buf, mode='w:gz') as tf:
        def add(repo_path, text):
            data = scrub(text).encode('utf-8')
            ti = tarfile.TarInfo(repo_path)
            ti.size = len(data)
            ti.mtime = int(time.time())
            ti.mode = 0o755 if repo_path.endswith(('.py', '.sh')) else 0o644
            tf.addfile(ti, io.BytesIO(data))
        for src, dst in FILES.items():
            if os.path.exists(src):
                add(dst, open(src, encoding='utf-8', errors='replace').read())
            else:
                missing.append(src)
        # Granted lane resumes (holds_step.py starts each once): a restarted orchestrator needs the open ones.
        for path in sorted(glob.glob(f'{HOME}/sec/ledger/resume-requests/*')):
            add('ops/state/resume-requests/' + os.path.basename(path), open(path, encoding='utf-8', errors='replace').read())
        for src, dst in LIVE_ON_AWS.items():
            p = subprocess.run(AWS + [f'cat {src}'], capture_output=True, text=True, timeout=60)
            if p.returncode == 0 and p.stdout:
                add(dst, p.stdout)
            else:
                missing.append('aws:' + src)
        add('ops/ssh-config.example', ssh_example())
        sb = secret_bundle()
        if sb:
            enc, names = sb
            ti = tarfile.TarInfo('ops/secrets/resume-secrets.tar.gpg')
            ti.size = len(enc)
            ti.mtime = int(time.time())
            ti.mode = 0o644
            tf.addfile(ti, io.BytesIO(enc))
            add('ops/secrets/README.md', SECRETS_README + ''.join(f'- `{n}`\n' for n in names))
        add('ops/completion-2026-12-12/STATUS.md', status_md())
    print(f'packed {len(FILES) - len(missing) + 2} files; missing: {missing}')
    if dry:
        return
    lockf = open(TRACKER_LOCK, 'w')
    fcntl.flock(lockf, fcntl.LOCK_EX)
    try:
        cmd = (f'set -e; rm -rf {STAGE}; mkdir -p {STAGE}; tar -xzf - -C {STAGE}; cd {TRK}; '
               f'test -z "$(git status --short)" || {{ echo DIRTY; git status --short | head; exit 3; }}; '
               f'git fetch -q origin; git merge -q --ff-only origin/main; '
               f'mkdir -p ops skills; cp -r {STAGE}/ops/. ops/; cp -r {STAGE}/skills/. skills/; '
               f'git status --short | head -50')
        p = subprocess.run(AWS + [cmd], input=buf.getvalue(), capture_output=True, timeout=300)
        print(p.stdout.decode(errors='replace')[-3000:], p.stderr.decode(errors='replace')[-1000:])
        if p.returncode != 0:
            raise SystemExit('staging failed')
        env = dict(os.environ, TRACKER_LOCK_HELD='1')
        g = subprocess.run(['python3', os.path.join(ORCH, 'gate_push.py'),
                            'ops: sync rules, skills, orchestration notes and tools for resuming'],
                           env=env, capture_output=True, text=True, timeout=1200)
        print((g.stdout + g.stderr)[-1200:])
        if g.returncode != 0:
            subprocess.run(AWS + [f'cd {TRK} && git reset --hard HEAD && git clean -fd ops/ skills/'], timeout=120)
            raise SystemExit(f'gate_push failed (rc={g.returncode}); reset tracker clean')
    finally:
        fcntl.flock(lockf, fcntl.LOCK_UN)


if __name__ == '__main__':
    main()
