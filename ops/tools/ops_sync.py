#!/usr/bin/env python3
"""Refresh ops/ and skills/ in the public tracker so work can resume from the repository alone.

Usage: python3 ops_sync.py [--dry-run | --check] [--message=TEXT]
Copies the current rules (AGENTS.md files), skills, orchestration notes, a regenerated STATUS.md and the
tools into the tracker, scrubs host addresses and other lab identifiers, and pushes through gate_push.py
under the tracker lock. Secrets are never copied: credential files, keys, state files with tokens and
anything matching the scrubbers stays out, and gate_push.py scans every push for the exact secret values.
Before that push, public_scan.py scans the staged ops/ and skills/ trees: any hit under ops/, and any hit
under skills/ other than an address-shaped one, refuses the push and resets the checkout, and so does a scan
that could not finish. --dry-run only packs the files; --check stages and scans them on the lab host, then
resets without pushing. Every run first rewrites aws-repos.txt from the clones on the lab host, and keeps the
old list when theirs can't be read whole or published as it is.
"""
import fcntl
import fnmatch
import io
import glob
import ipaddress
import json
import os
import re
import shlex
import subprocess
import sys
import tarfile
import time
import urllib.parse

HOME = '/home/user'
ORCH = '/tmp/opencode/completion-20261212'
TRACKER_LOCK = os.path.join(ORCH, '.tracker.lock')
SSH_BASE = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
TRACKER_HOST = os.environ.get('TRACKER_HOST', 'ovhvm1')
AWS = SSH_BASE + [TRACKER_HOST]
RUNS = '/srv/qubes-lab/runs/completion-20261212'
TRK = '/srv/qubes-lab/tracker'
STAGE = f'{RUNS}/ops-stage'
# Our other addresses (this workstation, retired hosts), one per line, readable by its owner only, on the lab host.
EXTRA_IPS = f'{RUNS}/.extra-scrub-ips'
# The audited upstream clones on the lab host, and the list of them that ops/REPRODUCE.md tells readers to clone;
# refresh_repo_list() rewrites the list from the clones on every run.
LAB_REPOS = '/srv/qubes-lab/repos'
REPOS_LIST = f'{ORCH}/aws-repos.txt'
# First line of ops/FILES.md. work_sync.py leaves out any folder that holds such a manifest: it is a copy of this export.
MANIFEST_TITLE = '# Where every file in ops/ and skills/ comes from'
LEDGER = f'{HOME}/sec/ledger'
sys.path.insert(0, LEDGER)
import public_scan  # noqa: E402  the push gate; scrub() reuses its address patterns and e-mail allow-list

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
    f'{LEDGER}/public_scan.py': 'ops/tools/public_scan.py',
    f'{LEDGER}/test_public_scan.py': 'ops/tools/test_public_scan.py',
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
    f'{HOME}/sec/ledger/radicle/seed-boost.sh': 'ops/tools/radicle/seed-boost.sh',
    f'{HOME}/sec/ledger/run_lane2.sh': 'ops/tools/run_lane2.sh',
    f'{HOME}/sec/ledger/briefs/SEC-WRITER.template.md': 'ops/tools/SEC-WRITER.template.md',
    f'{HOME}/sec/ledger/resume_when_idle.sh': 'ops/tools/resume_when_idle.sh',
    f'{HOME}/sec/ledger/lane_stop.sh': 'ops/tools/lane_stop.sh',
    f'{HOME}/sec/ledger/briefs/XFAM-REVIEW.template.md': 'ops/tools/XFAM-REVIEW.template.md',
    f'{HOME}/sec/ledger/briefs/ENTRY-POINTS.template.md': 'ops/tools/ENTRY-POINTS.template.md',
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
    f'{HOME}/sec/ledger/test_model_routing.py': 'ops/tools/test_model_routing.py',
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
    f'{HOME}/sec/ledger/test_docs_publish_parts.py': 'ops/tools/test_docs_publish_parts.py',
    f'{HOME}/sec/ledger/docs_loop.sh': 'ops/tools/docs_loop.sh',
    f'{HOME}/sec/ledger/work_sync.py': 'ops/tools/work_sync.py',
    f'{HOME}/sec/ledger/work_mirror.py': 'ops/tools/work_mirror.py',
    f'{HOME}/sec/ledger/test_work_sync.py': 'ops/tools/test_work_sync.py',
    f'{HOME}/sec/ledger/test_work_sync_frozen.py': 'ops/tools/test_work_sync_frozen.py',
    f'{HOME}/sec/ledger/test_work_sync_scan.py': 'ops/tools/test_work_sync_scan.py',
    f'{HOME}/sec/ledger/hold_new_target_items.py': 'ops/tools/hold_new_target_items.py',
    f'{HOME}/sec/ledger/docs.queue': 'ops/state/docs.queue',
    f'{HOME}/sec/ledger/findings.queue': 'ops/state/findings.queue',
    f'{HOME}/sec/ledger/xenwave_coverage.py': 'ops/tools/xenwave_coverage.py',
    f'{HOME}/sec/ledger/xenwave_prompts.py': 'ops/tools/xenwave_prompts.py',
    f'{HOME}/sec/ledger/xen-AGENTS.md': 'ops/tools/xen-AGENTS.md',
    f'{HOME}/sec/ledger/xenlab.queue': 'ops/state/xenlab.queue',
    f'{HOME}/sec/ledger/xenqi.queue': 'ops/state/xenqi.queue',
    f'{HOME}/sec/ledger/xenwave.queue': 'ops/state/xenwave.queue',
    f'{HOME}/sec/ledger/xenwave-chunks.tsv': 'ops/state/xenwave-chunks.tsv',
    f'{HOME}/sec/ledger/xenwave-onego.tsv': 'ops/state/xenwave-onego.tsv',
    f'{HOME}/sec/ledger/xenwave-secondpass.json': 'ops/state/xenwave-secondpass.json',
    f'{HOME}/sec/ledger/xenwave-variant-gaps.json': 'ops/state/xenwave-variant-gaps.json',
    f'{HOME}/sec/ledger/xenwave.main.held': 'ops/state/xenwave.main.held',
    f'{HOME}/sec/ledger/xenwave.pilot.held': 'ops/state/xenwave.pilot.held',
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
    **{f'{LEDGER}/{n}': f'ops/tools/{n}' for n in ('test_ops_sync.py', 'test_credential_scope.py', 'test_resume_holds.py')},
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
# Rule, tool and template files that complete the setup for someone rebuilding it (ops/REPRODUCE.md, 17 Dec).
FILES.update({
    f'{ORCH}/ops/REPRODUCE.md': 'ops/REPRODUCE.md',
    f'{ORCH}/ISSUE-FIX-RULES.md': 'ops/completion-2026-12-12/ISSUE-FIX-RULES.md',
    f'{ORCH}/REVIEW-RULES.md': 'ops/completion-2026-12-12/REVIEW-RULES.md',
    f'{ORCH}/RULE-A3.txt': 'ops/completion-2026-12-12/RULE-A3.txt',
    f'{ORCH}/RULE-MATRIX.txt': 'ops/completion-2026-12-12/RULE-MATRIX.txt',
    f'{ORCH}/RULE-SUFFIX.txt': 'ops/completion-2026-12-12/RULE-SUFFIX.txt',
    f'{ORCH}/qmp_backup.py': 'ops/tools/qmp_backup.py',
    REPOS_LIST: 'ops/state/aws-repos.txt',
    f'{ORCH}/aws-community-repos.txt': 'ops/state/aws-community-repos.txt',
    f'{ORCH}/qubesos-org-repos.json': 'ops/state/qubesos-org-repos.json',
    f'{HOME}/.omo/agent/extensions/goal-refusal-guard.ts': 'ops/omo/extensions/goal-refusal-guard.ts',
    f'{LEDGER}/aws_lab_launch.py': 'ops/tools/cloud/aws_lab_launch.py',
    f'{LEDGER}/models_sentence.py': 'ops/tools/models_sentence.py',
    f'{LEDGER}/prose_ab_blind.py': 'ops/tools/prose_ab_blind.py',
    f'{LEDGER}/jq-template-general.txt': 'ops/tools/jq-template-general.txt',
    f'{LEDGER}/jq-template-newpr-JQ21.txt': 'ops/tools/jq-template-newpr.txt',
    f'{LEDGER}/jq-template-JQ25.txt': 'ops/tools/jq-template-JQ25.txt',
    **{f'{LEDGER}/briefs/{b}.prompt.md': f'ops/tools/examples/{b}.prompt.md'
       for b in ('REMOTE-SMOKE-20261214', 'RPC-SMOKE-20261214', 'DRIVER-SMOKE-20261215', 'CHAIN-SMOKE-20261214')},
})
# Added 18 Dec: the tests and helpers of egress_allow.py (egress_fakes.py joins them once its made-up AWS key is built at
# run time, as public_scan.py refuses a literal of that shape), the mail bridge for judged sends, the guard against
# ImageMagick's import, and one-off experiment scripts from 10 to 12 December that nothing runs, kept for the record.
# Left out on purpose: ~/.local/bin/npm and npx, node's own shims, and diff.js, files.js, prompt-url-widget.js and tps.js
# in ~/.omo/agent/extensions/, stubs omo generates itself.
FILES.update({
    f'{LEDGER}/egress_world.py': 'ops/tools/egress_world.py',
    f'{LEDGER}/test_egress_allow.py': 'ops/tools/test_egress_allow.py',
    f'{LEDGER}/test_egress_allow_ovh.py': 'ops/tools/test_egress_allow_ovh.py',
    f'{LEDGER}/hydroxide_serve.sh': 'ops/tools/hydroxide_serve.sh',
    f'{HOME}/.local/bin/import': 'ops/tools/bin/import',
    **{f'{ORCH}/{n}': f'ops/tools/oneoff/{n}' for n in ('t6l-gui.sh', 't6l-pt-guest.py', 't6l-pt-wrap.sh', 't6l-pt.sh',
                                                         't6l-salt.sh', 't6l-salt2.sh')},
    **{f'{HOME}/sec/{n}': f'ops/tools/oneoff/{n}' for n in ('build_inquiry.sh', 'fw11352.sh', 'fw11352b.sh', 'u.py')},
})
# A line that ops/FILES.md shows under a folder's heading.
FOLDER_NOTES = {'ops/tools/oneoff': 'One-off experiment scripts from 10 to 12 December, kept for the record. They are not '
                                    'part of the setup, and no automation or tool runs them.'}
# Backups that people and editors leave beside a file (BRIEF.md.bak-20261217T2112Z, x.orig, x~). A folder copied whole,
# from this machine or from another host, leaves them out.
BACKUPS = ('*.bak', '*.bak-*', '*.orig', '*~')


def _is_backup(name: str) -> bool:
    return any(fnmatch.fnmatchcase(name, pattern) for pattern in BACKUPS)


def _copied_files(root: str):
    """The files of a folder copied whole from this machine, without backups, backup-named folders and caches."""
    for folder, subdirs, names in os.walk(root):
        subdirs[:] = [d for d in subdirs if d not in ('__pycache__', '.pytest_cache') and not _is_backup(d)]
        yield from (os.path.join(folder, n) for n in names if not _is_backup(n))


# Hand-written placeholder templates for the files that hold secrets; templates/home/ mirrors the home directory.
for _path in _copied_files(f'{ORCH}/ops/templates'):
    FILES[_path] = 'ops/templates/' + os.path.relpath(_path, f'{ORCH}/ops/templates')
# Files whose live copy is on another host. A folder brings its files, without backups. By default a file lands at
# ops/hosts/<host><path>; one identical to a file packed from this machine is not published twice (ops/FILES.md lists
# every place it is installed).
REMOTE = {
    TRACKER_HOST: ['/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/README.md',
            '/srv/qubes-lab/scripts/gate-commit-push.py', '/srv/qubes-lab/scripts/refresh_repos.sh',
            '/srv/qubes-lab/scripts/public_scan.py',
            '/srv/qubes-lab/scripts/boot-qubes-vm.sh', '/srv/qubes-lab/scripts/dom0-exec-locked.sh',
            '/srv/qubes-lab/scripts/dom0-exec.py', '/srv/qubes-lab/scripts/install-qubes-vm.sh',
            '/srv/qubes-lab/scripts/prep-qubes-iso.sh', '/srv/qubes-lab/scripts/run-static-analysis.sh',
            '/srv/qubes-lab/scripts/screendump.py',
            '/srv/qubes-lab/runs/completion-20261212/publish_proof.py', '/srv/qubes-lab/runs/completion-20261212/add_traces.py',
            '/srv/qubes-lab/runs/completion-20261212/gh_attach.py', '/srv/qubes-lab/runs/completion-20261212/clone_new_repos.py',
            '/srv/qubes-lab/radicle/README.md', '/srv/qubes-lab/radicle/install.sh', '/srv/qubes-lab/radicle/sync-tracker.sh',
            '/srv/qubes-lab/radicle/sync-lfs.sh', '/srv/qubes-lab/radicle/sync-backups.sh',
            '/srv/qubes-lab/radicle/sync-perf-review.sh'],
    'aws2': ['/srv/lanes/AGENTS.md', '/srv/lanes/WRITER-CARD.md', '/srv/lanes/verify-template.md',
             '/srv/lanes/DOCS-FABLE.template.md', '/srv/lanes/council.py', '/srv/lanes/prose_writer.py', '/srv/lanes/run_lane.sh',
             '/srv/lanes/run_lane2.sh', '/srv/lanes/run_lane_rpc.py', '/srv/lanes/run_chain.sh', '/srv/lanes/run_chain2.sh',
             '/srv/lanes/lane_stop.sh', '/srv/lanes/lane_idle.sh', '/srv/lanes/writer_gemini_guard.py', '/srv/lanes/rules',
             '/srv/lanes/tools/README.md', '/srv/lanes/tools/render_md.py', '/srv/lanes/tools/gw_mux_client.ts',
             '/root/.omo/omo.jsonc', '/root/.omo/agent/settings.json', '/root/.omo/agent/refusal-fallback.json',
             '/root/.omo/agent/extensions/refusal-fallback.ts', '/root/.omo/agent/AGENTS.md', '/root/setup.sh', '/root/pkgs.txt',
             '/etc/systemd/system/gw-mux-client.service', '/etc/ssh/sshd_config.d/90-tunnel-clientalive.conf',
             '/etc/ssh/sshd_config.d/99-lab-concurrency.conf', '/root/.ssh/config'],
}
REMOTE_REPO_PATH = {
    (TRACKER_HOST, '/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/README.md'): 'ops/completion-2026-12-12/JUDGE-QUEUE-README.md',
    ('aws2', '/root/.ssh/config'): 'ops/hosts/aws2/root/.ssh/config.example',
}
# Published before and retired since, so removed from the tracker: the queues so that nobody restarts them, and a backup
# that a folder copy brought along before folder copies left backups out.
REMOVE = ('ops/state/resubmit-prose.queue', 'ops/state/resubmit-wave1.queue', 'ops/state/resubmit-wave2.queue',
          'ops/hosts/aws2/srv/lanes/rules/BRIEF.md.bak-20261217T2112Z')
# The agent's omo memory. Its instructions go out under ops/memory/; the run state, cost and account notes stay here.
MEMORY = f'{HOME}/.omo/memory/agents/sec-f89c8a10/repo'
MEMORY_FILES = ('system/human.md', 'system/boundaries.md', 'system/agreements.md', 'system/self-aware.md',
                'system/project.md', 'reference/past-user-instructions.md', 'reference/omo-orchestration-facts.md',
                'reference/self/observations.md', 'reference/self/ARCHIVE.md')
# People whose notes come from public messages only: GitHub, public list archives, the forum and the public status room.
MEMORY_PEOPLE = ('arkenoi', 'ben-grande', 'emanruse', 'fepitre', 'human', 'marmarek', 'marmarta', 'palainp', 'parulin',
                 'reynir', 'stefano-stabellini', 'uberfubar')
# Names of the people we wrote to by private mail, one per line (in the encrypted bundle, never published).
PRIVATE_NAMES_FILE = f'{HOME}/.config/qubes-private-correspondents'
# Logs and notes that can quote private mail; their entries go through the same filter as the memory's.
PRIVATE_FILTERED = {f'ops/completion-2026-12-12/{n}' for n in ('ACTIONS.md', 'ORCH-NOTES.md', 'STATUS.md', 'PX0-PLAN.md',
                                                              'TRACKER-CORRECTIONS-PENDING.md', 'matrix-LANES.md',
                                                              'matrix-LEADS.md')}
for _skill in ('qubes-code-quality', 'qubes-description-quality'):
    for _path in _copied_files(f'{HOME}/.omo/agent/skills/{_skill}'):
        FILES.setdefault(_path, 'skills/' + os.path.relpath(_path, f'{HOME}/.omo/agent/skills'))
SSH_HOSTS = ('aws', 'aws2', 'aws3', 'aws4', 'aws7', 'lanes4', 'dom0', 'dom0-raw', 'aws3-lab-dom0', 'aws4-lab-dom0', 'perf2bm',
             'perf3bm', 'e2e1', 'e2e1-dom0', 'e2e1-lab2-dom0', 'e2e1-lab3-dom0', 'e2e1-lab4-dom0')

def _third_party_names():
    """OVH server names on the workspace rules' "never touch" line belong to another project, not to this lab."""
    try:
        lines = open(f'{HOME}/AGENTS.md', encoding='utf-8').read().splitlines()
    except OSError:
        return []
    return sorted({n for line in lines if 'ever touch' in line for n in re.findall(r'\bns\d{6,8}\b', line)})


_THIRD_PARTY = _third_party_names()
# An amount, bare or after a dollar sign. It ends on a digit, and no word, dot or hyphen touches it, so a version, a
# date, a percentage or part of a name is never one.
_AMOUNT = r'(?:(?<![\w$])\$\s?|(?<![\w.$-]))\d(?:[\d,.]*\d)?(?![\w%]|[.,]\d)'
# Identifiers that never belong in public text, whatever the file (skills/ included).
SCRUB_IDS = [(re.compile(p), r) for p, r in [
    (r'\b172\.31\.\d{1,3}\.\d{1,3}\b', '<private-ip>'),
    (public_scan.IDENTIFIERS['aws-internal-hostname'], '<cloud-host>'),
    (r'\bi-[0-9a-f]{8}(?:[0-9a-f]{9})?\b', '<aws-instance-id>'),
    (r'\b(?:ami|eipalloc|eni|igw|lt|nat|rtb|sg|snap|subnet|vol|vpc)-[0-9a-f]{8}(?:[0-9a-f]{9})?\b', '<aws-resource-id>'),
    (r'\b(arn:aws[\w-]*:[\w-]*:[\w-]*:)\d{12}\b', r'\1<aws-account>'),
    (r'("OwnerId"\s*:\s*")\d{12}\b', r'\1<aws-account>'),
    (r'\bec2-\d+-\d+-\d+-\d+\.[a-z0-9.-]*amazonaws\.com\b', '<cloud-host>'),
    (r'\b[a-z0-9-]+\.compute(?:-1)?\.(?:amazonaws\.com|internal)\b', '<cloud-host>'),
    (r'\b[\w.-]+\.your-server\.de\b', '<cloud-host>'),
    (r'\b(?:[\w-]+\.)?(?:vps\.ovh\.(?:net|ca|us)|ip-\d{1,3}-\d{1,3}-\d{1,3}\.(?:eu|net|us))\b', '<cloud-host>'),
    (r'\bdisp4869\b', '<local-dispvm>'),
    (r'systemd\.machine_id=[0-9a-f]{32}', 'systemd.machine_id=<machine-id>'),
    *([(r'\b(?:' + '|'.join(map(re.escape, _THIRD_PARTY)) + r')(?:\.ip-[\d-]+\.[a-z]{2,})?\b', '<third-party server>')]
      if _THIRD_PARTY else []),
    (r'\bns\d{6,8}(?:\.ip-[\d-]+\.[a-z]{2,})?\b', '<ovh-server>'),
    (r'(?i)\b[a-z]{2}(?:\d+-ovh(?:us|ca)?|\d{4,}-(?:ks|sys|ripe))\b', '<account>'),  # OVH, Kimsufi, SoYouStart, RIPE handles
    (r'(?i)\b((?:order|invoice)s?(?:[\s_-]?(?:id|no\.?|number))?[^\w\n.;]{0,6}(?:\n[^\S\n]*[^\w\s.;]{0,2})?)'
     r'(?:[a-z]{1,3}-?)?\d{6,}\b', r'\1<order-id>'),
    (r'(?i)\bUS(?:D\s?|\$\s?)\d[\d,.]*(?:\s?[km]\b)?', '<cost>'),
    (r'(?i)\b\d[\d,.]*\s?USD\b', '<cost>'),
    (r'(?i)\$\d[\d,.]*\s*(?:/|per\s+|an?\s+)(?:day|hour|month|week|year|h)\b', '<cost>'),
    (r'(?i)(?:\bEUR\s?|€\s?)\d[\d,.]*|\b\d[\d,.]*\s?(?:€|EUR\b)', '<cost>'),
    (r'(?i)(?<![\w$])\$\d[\d,.]*\s+(?:extra\s+)?(?:costs?|total|spent|budget)\b', '<cost>'),
    # Dollars with cents, also after a decimal comma, but not awk's substr($1,1,12) or substr($1,12).
    (r'(?<![\w$])\$\s?\d[\d,]*\.\d{2,}(?![\w%]|[.,]\d)|(?<![\w$(])\$\s?\d+,\d\d(?![\w%]|[.,]\d)', '<cost>'),
    # A sum of amounts, or of amounts and costs the rules above replaced, before VAT or tax. A percentage stays.
    (r'(?i)(?=(?:<cost>\s?\+\s?)*\$?\s?\d)(?:<cost>|' + _AMOUNT + r')(?:\s?\+\s?(?:<cost>|' + _AMOUNT + r'))*'
     r'(?:\s?(?:(?:incl\.?|excl\.?|including|excluding|plus|\+)\s?)?(?:VAT|tax)\b|(?=\s?\+\s?\d+(?:[.,]\d+)?%\s?(?:VAT|tax)\b))',
     '<cost>'),
    (r'(?i)(<cost>(?:\s[a-z]+)?\s?\+\s?~?)' + _AMOUNT, r'\1<cost>'),  # the rest of a sum whose first amount is a cost
    (r"(?i)\b((?:paid|charged|billed)\s+(?:by|with|via|using|to)\s+)(?:[\w'-]+\s+){0,3}?(?:(?:credit|debit|prepaid)\s+)?"
     r'(?:cards?|(?:visa|mastercard|amex|maestro)(?:\s+card)?|paypal|sepa(?:\s+(?:direct\s+debit|transfer))?'
     r'|(?:bank\s+|wire\s+)?transfer|direct\s+debit)\b(?:\s+on\s+file|\s+ending(?:\s+in)?\s+\d{4})?', r'\1<payment-method>'),
    (r'orderPassword=\w+', 'orderPassword=<redacted>'),
    (r'LUKS passphrase \x60[^\x60]+\x60', 'LUKS passphrase (see the boot script on the lab host)'),  # \x60 (a backtick) keeps this rule from matching its own line
]]
_NOT_GLOBAL_V4 = (r'(?!(?:0|10|127)\.)(?!100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.)(?!169\.254\.)'
                  r'(?!172\.(?:1[6-9]|2\d|3[01])\.)(?!192\.(?:0\.[02]|168)\.)(?!198\.(?:1[89]|51\.100)\.)'
                  r'(?!203\.0\.113\.)(?!2(?:2[4-9]|[34]\d|5[0-5])\.)')
_OCTET = r'(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)'
_EMAIL = (r'(?<![\w.+-])(?!(?:' + '|'.join(map(re.escape, public_scan.PUBLIC_EMAILS)) + r')(?![\w-]|\.[\w-]))'
          r'[\w.+-]+@(?!(?:[\w-]+\.)*(?:' + '|'.join(map(re.escape, public_scan.PUBLIC_EMAIL_DOMAINS)) + r')(?![\w-]|\.[\w-]))'
          r'[\w-]+(?:\.[\w-]+)+')
# Address-shaped text: dropped from ops/, kept in skills/, whose guides and tools carry version numbers, DNS resolver
# constants and systemd unit names that look like addresses. Of these rules work/ gets the mail rules as they are and the
# version rule only where the scan would report the number; work_mirror.py decides public addresses by kind.
SCRUB_ADDR = [(re.compile(p), r) for p, r in [
    (r'(?i)\b((?:whonix|kicksecure|xen|qubes|kernel|linux|rpm|tor|debian|fedora|python|version|release)[ -]v?)'
     rf'(?:{_OCTET}\.){{3}}{_OCTET}(?!\w|\.\d)', r'\1<version>'),
    # The dots can be escaped as in a regex literal, and a backslash escape (\b, \n) can come just before.
    (r'(?:(?<![\w.\\])|(?<=\\[A-Za-z]))' + _NOT_GLOBAL_V4.replace(r'\.', r'\\*\.')
     + rf'(?:{_OCTET}\\*\.){{3}}{_OCTET}(?!\w|\\*\.\d)', '<public-ip>'),
    (r'(?<![\w:])[23][0-9A-Fa-f]{3}:(?:[0-9A-Fa-f]{0,4}:){1,6}[0-9A-Fa-f]{0,4}(?![\w:])', '<public-ip>'),
    (r'(?i)<' + _EMAIL + '>', '<email>'),
    (r'(?i)' + _EMAIL, '<email>'),
]]
SCRUB_RE = SCRUB_IDS + SCRUB_ADDR  # work_sync.py sends these to the lab host for work/, as SCRUB_ADDR says
# Candidates for the exact pass: whatever public_scan.py would test, decided as it does: ipaddress's is_global, multicast
# groups excepted.
_IP_SHAPES = (re.compile(r'(?<![\w.])(?:\d{1,3}\.){3}\d{1,3}(?!\w|\.\d)'), public_scan.IPV6,
              re.compile(r'(?<![\w:])[23][0-9A-Fa-f]{3}:[0-9A-Fa-f:]*[0-9A-Fa-f](?![\w:])'))


def _global_ip(m):
    raw = m.group(0)
    # public_scan.IPV6 can take the colon after an address. It is trimmed as public_scan.py and work_mirror.py trim it,
    # and kept after the placeholder.
    colon = ':' if raw.endswith(':::') or (raw.endswith(':') and not raw.endswith('::')) else ''
    try:
        ip = ipaddress.ip_address(raw.removesuffix(colon))
    except ValueError:
        return raw
    return '<public-ip>' + colon if ip.is_global and not ip.is_multicast else raw


# Networks that every such setup shares (Qubes' qube networks, QEMU's user network, the default libvirt and Docker
# bridges): an address in them is an example, not one of ours.
_SHARED_NETS = tuple(ipaddress.ip_network(n) for n in ('10.137.0.0/16', '10.138.0.0/16', '10.139.0.0/16', '10.0.2.0/24',
                                                       '192.168.122.0/24', '172.17.0.0/16'))


def _identifying(value):
    '''Whether an address of one of our hosts says something about it: not loopback, link-local or another special
    block, and not in a network every such setup shares.'''
    try:
        ip = ipaddress.ip_address(value)
    except ValueError:
        return False
    return not (ip.is_loopback or ip.is_link_local or ip.is_unspecified or ip.is_multicast or ip.is_reserved
                or any(ip in net for net in _SHARED_NETS))


_EC2_NAME = re.compile(public_scan.IDENTIFIERS['aws-internal-hostname'])
_HOST_NAME = re.compile(r'(?i)[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*')


def _ec2_addresses(text):
    '''The private addresses that EC2 host names in text carry: the name ip-A-B-C-D carries the address A.B.C.D, also
    with its dashes escaped as in a regex literal.'''
    return {'.'.join(m.group(0).replace('\\', '')[3:].split('.')[0].split('-')) for m in _EC2_NAME.finditer(text)}


def _lab_addresses():
    '''Our hosts' addresses in ~/.ssh/config and ~/.ssh/known_hosts, private ones and those in EC2 host names
    included, read at run time so that this file never holds them.'''
    ips = set()
    for name in ('config', 'known_hosts'):
        try:
            text = open(f'{HOME}/.ssh/{name}', encoding='utf-8').read()
        except OSError:
            continue
        for rx in _IP_SHAPES:
            ips |= {m.group(0) for m in rx.finditer(text) if _identifying(m.group(0))}
        ips |= {a for a in _ec2_addresses(text) if _identifying(a)}
    return ips


def _exact_rx(addrs):
    '''One pattern for the given addresses that also finds them with their dots escaped as in a regex literal. An IPv4
    address can stand beside a colon (ip:22, host:ip); an IPv6 one can't, as the colon would make it a longer one.'''
    branches = []
    for v6 in (False, True):
        alts = sorted((re.escape(a).replace(r'\.', r'\\*\.') for a in addrs if (':' in a) == v6), key=len, reverse=True)
        if alts:
            colon = ':' if v6 else ''
            branches.append(rf'(?:(?<![\w.{colon}\\])|(?<=\\[A-Za-z]))(?:' + '|'.join(alts) + rf')(?![\w{colon}]|\\*\.\d)')
    return re.compile('|'.join(branches))


_LAB_ADDRS = _lab_addresses()
_LAB_IPS = _exact_rx(_LAB_ADDRS) if _LAB_ADDRS else None


def own_pattern():
    '''Every address of ours that must never be published, as one pattern: the hosts in ~/.ssh/config and known_hosts,
    the lab host's own addresses (as hostname -I gives them, and the private address in an EC2 host name) and its list
    of our other addresses. It stays in memory and is never printed; a part that is missing, cut short or readable by
    others stops the run, and so does a lab host outside EC2 that names no address of its own.'''
    p = subprocess.run(AWS + [f'stat -c "%a %s" {EXTRA_IPS} && hostname && hostname -I && cat {EXTRA_IPS}'],
                       capture_output=True, timeout=120)
    head, _, rest = p.stdout.partition(b'\n')
    host, _, rest = rest.partition(b'\n')
    assigned, _, body = rest.partition(b'\n')
    mode, _, size = head.decode(errors='replace').partition(' ')
    if p.returncode or not size.isdigit() or len(body) != int(size):
        raise SystemExit(f'could not read all of {EXTRA_IPS} on the lab host (exit {p.returncode})')
    if mode not in ('400', '600'):
        raise SystemExit(f'{EXTRA_IPS} on the lab host must be readable by its owner only (mode 600)')
    name = host.decode(errors='replace').strip()
    ec2 = _EC2_NAME.fullmatch(name)
    # An address in place of the name means the lines are out of step; a name that only contains an EC2 one (another
    # domain, more text) carries an address that would go unscrubbed.
    if not _HOST_NAME.fullmatch(name) or _IP_SHAPES[0].fullmatch(name) or not ec2 and _EC2_NAME.search(name):
        raise SystemExit('the lab host did not give a valid host name, so its own addresses are not known')
    try:
        own = {str(ipaddress.ip_address(a)) for a in assigned.decode(errors='replace').split()}
    except ValueError:
        raise SystemExit('the lab host listed something other than an address as its own') from None
    if ec2:
        try:
            own |= {str(ipaddress.ip_address(a)) for a in _ec2_addresses(name)}
        except ValueError:
            raise SystemExit('the lab host did not give a valid EC2 host name, so its own private address is not known') from None
    elif not any(_identifying(a) for a in own):
        raise SystemExit('the lab host is outside EC2 and named no address of its own, so it could not be scrubbed')
    listed = set()
    for n, line in enumerate(body.decode(errors='replace').splitlines(), 1):
        value = line.strip()
        if not value or value.startswith('#'):
            continue
        try:
            ipaddress.ip_address(value)
        except ValueError:
            raise SystemExit(f'{EXTRA_IPS} line {n} on the lab host is not an address') from None
        listed.add(value)
    if not _LAB_ADDRS or not listed:
        raise SystemExit(f'~/.ssh/config or {EXTRA_IPS} on the lab host lists no address, so ours could not be scrubbed')
    return _exact_rx({a for a in _LAB_ADDRS | listed | own if _identifying(a)})


PASSFILE = os.path.join(ORCH, 'RESUME-PASSPHRASE.txt')


def secret_bundle():
    """Encrypted tarball of the credentials, keys and signing key needed to resume (gpg AES256, strong s2k)."""
    import glob
    if not os.path.exists(PASSFILE):
        return None
    files = [f'{HOME}/{n}' for n in ('aws', 'aws2', 'aws5', 'aws6', 'aws7', 'ghub', 'hetzner', 'ovh', 'ovh2', 'ovh3', 'ovh4', 'ovh5', 'ovh6', 'matrix-org-tok', '.proton', '.gitconfig')]
    files += [f'{HOME}/.config/hydroxide/{n}' for n in ('auth.json', 'bridge.pass', 'endpoint.txt')]
    files += [f'{HOME}/.config/qubes-style-denylist', PRIVATE_NAMES_FILE, f'{HOME}/sec/ledger/work_sync.exclude']
    files += [f'{HOME}/sec/ledger/egress.conf']  # lab firewall ids for egress_allow.py
    files += [f'{HOME}/.config/opencode/{n}' for n in ('opencode.json', 'cli.json', 'service.json')]
    files += sorted(p for p in glob.glob(f'{HOME}/.ssh/*') if os.path.isfile(p))
    files += sorted(p for p in glob.glob(f'{HOME}/.radicle-backup/**', recursive=True) if os.path.isfile(p))
    # verbatim user messages from before 9 Dec: only in the 8 Dec backup, so not regenerable from the transcript backups
    files += [f'{HOME}/sec/ledger/{n}' for n in ('past-user-messages-pre-1209.md', 'past-user-messages-pre-1209.jsonl',
                                                  'pre-1209-instructions-delta.md')]
    files += [f'{HOME}/desktop-plus/github-work.user.js']  # GitHub Work userscript: unlisted distribution, only in the encrypted bundle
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
Hetzner), the Proton mail bridge login, SSH keys and `~/.ssh/config`, `~/.gitconfig`, and the commit-signing
GPG key with its owner trust. It is encrypted with GnuPG (AES-256, iterated and salted S2K, 65 M iterations) under a
long random passphrase. The passphrase is NOT in this repository; the owner keeps it.

Restore on a new machine:

    gpg --pinentry-mode loopback --decrypt ops/secrets/resume-secrets.tar.gpg > /tmp/resume.tar   # asks for the passphrase
    mkdir -p ~/restore && tar -xf /tmp/resume.tar -C ~/restore && shred -u /tmp/resume.tar
    cp -a ~/restore/home/user/. ~/          # credential files, ~/.ssh, ~/.config/hydroxide, ~/.gitconfig
    chmod 600 ~/aws ~/aws2 ~/ghub ~/ovh* ~/hetzner ~/matrix-org-tok ~/.proton ~/.ssh/*ed25519 ~/.ssh/perf3bm-push 2>/dev/null
    gpg --import ~/restore/gpg/C639016166787AC6.secret.asc && gpg --import-ownertrust < ~/restore/gpg/ownertrust.txt

Then follow `ops/RESUME.md`. The bundle is regenerated by `ops/tools/ops_sync.py` whenever it runs on the
workstation that has the passphrase.

Contents of the current bundle:

"""

def scrub(text, path=''):
    """Replace lab identifiers and private data with placeholders. Files under skills/ keep address-shaped text
    and lose only our hosts' exact addresses and the identifiers in SCRUB_IDS."""
    if _LAB_IPS:
        text = _LAB_IPS.sub('<host-ip>', text)
    skill = path.startswith('skills/')
    for rx, rep in (SCRUB_IDS if skill else SCRUB_RE):
        text = rx.sub(rep, text)
    if not skill:
        for rx in _IP_SHAPES:
            text = rx.sub(_global_ip, text)
    return text


def ssh_example(text, where='~/.ssh/config'):
    """The host aliases of an ssh config with their addresses removed (generic scrubbing removes any left in other lines)."""
    out, keep = [], False
    for line in text.splitlines(keepends=True):
        if line.startswith('Host '):
            names = line.split()[1:]
            keep = any(n in SSH_HOSTS for n in names)
        if keep:
            if re.match(r'(?i)\s*HostName\s', line) and not line.strip().endswith(' dom0'):
                line = re.sub(r'(?i)(HostName)\s+\S+', r'\1 <address: see ops/RESUME.md section 3>', line)
            out.append(line)
    return (f'# Example {where} entries used by the audit (addresses removed).\n'
            '# Fill in HostName from your own hosts (ops/REPRODUCE.md, ops/RESUME.md section 3).\n\n' + ''.join(out))


def _where(host, path):
    return f'{host} `{path.replace(HOME, "~")}`'


# Runs on the other host before tar: prints the paths that are there, and fails on one it can't look up for another
# reason than that it isn't there.
_LIST_PRESENT = ('import os, sys\nfor p in sys.argv[1:]:\n    try: os.lstat(p)\n'
                 '    except (FileNotFoundError, NotADirectoryError): continue\n    print(p)')


def remote_files(host, paths, missing):
    """Read files and folders on another host in one tar stream, without backups; yields (path there, text). A path
    that isn't there is only listed as missing. One that can't be looked up or read, a stream cut short and a stream
    without a single file stop the run."""
    rel = ' '.join(shlex.quote(p.lstrip('/')) for p in paths)
    skip = ' '.join('--exclude=' + shlex.quote(p) for p in ('__pycache__', *BACKUPS))
    cmd = (f'cd / && present=$(python3 -c {shlex.quote(_LIST_PRESENT)} {rel}) && '
           f'printf %s "$present" | tar {skip} -cf - -T -')
    p = subprocess.run(SSH_BASE + [host, cmd], capture_output=True, timeout=300)
    stop = SystemExit(f'reading the files on {host} failed or was cut short (exit {p.returncode}), '
                      'so this export would be incomplete')
    if p.returncode:
        raise stop
    try:
        with tarfile.open(fileobj=io.BytesIO(p.stdout)) as tf:
            members = tf.getmembers()
            # tar ends a whole stream with two zero blocks right after the last member. tarfile takes a stream cut
            # between two files for a whole one, so check that the blocks are where its reading stopped.
            if not p.stdout[tf.offset:].startswith(bytes(2 * tarfile.BLOCKSIZE)):
                raise stop
            files = [('/' + m.name, tf.extractfile(m).read().decode('utf-8', 'replace')) for m in members if m.isfile()]
    except tarfile.TarError:
        raise stop from None
    if not files:
        raise SystemExit(f'no file came back from {host}, so this export would be incomplete')
    for path in paths:
        if not any(f == path or f.startswith(path + '/') for f, _ in files):
            missing.append(f'{host}:{path}')
    yield from files


# Runs on the lab host with the folder of the clones as its argument: prints name|origin fetch URL|HEAD for each
# folder in it that holds .git or is a bare repository. It exits non-zero on anything it can't read (a folder it may
# not enter, a git error other than "not a repository", such as dubious ownership), so a clone is never left out
# quietly. The ceiling keeps git from answering for a repository above a clone whose .git is broken, and LC_ALL=C
# keeps git's messages in English for the check.
_LIST_CLONES = '''import os, subprocess, sys
os.environ.update(GIT_CEILING_DIRECTORIES=sys.argv[1], LC_ALL="C")
def git(path, *args):
    p = subprocess.run(["git", "-C", path, *args], capture_output=True, text=True)
    return p.returncode, p.stdout.strip(), p.stderr.strip()
for name in os.listdir(sys.argv[1]):
    path = os.path.join(sys.argv[1], name)
    try:
        os.lstat(os.path.join(path, ".git"))
    except (FileNotFoundError, NotADirectoryError):
        code, out, err = git(path, "rev-parse", "--is-bare-repository")
        if code and "not a git repository" not in err and not err.endswith("Not a directory"):
            sys.exit(f"{name}: {err}")
        if code or out != "true":
            continue
    url, head = git(path, "remote", "get-url", "origin"), git(path, "rev-parse", "--verify", "HEAD")
    if url[0] or head[0]:
        sys.exit(f"{name}: {url[2] or head[2]}")
    print(name, url[1], head[1], sep="|")
'''
# A line of that list: a folder name other than . and .., an origin URL in printable ASCII without spaces or |, and
# a full commit id.
_CLONE_LINE = re.compile(r'(?!\.\.?\|)([\w.][\w.-]*)\|([!-{}~]+)\|([0-9a-f]{40})', re.ASCII)


class RepoListError(Exception):
    """Why the lab host's list of its clones can't replace aws-repos.txt."""


def _public_url(url: str) -> bool:
    """Whether an origin URL can be published as it is: http(s), git or ssh, with a host and a valid port, no
    password, no user name but ssh's git (a token or key id can stand in for one) and no query or fragment (where a
    token can sit too)."""
    try:
        u = urllib.parse.urlsplit(url)
        u.port  # noqa: B018  reading it is what checks it: https://user:TOKEN/x.git puts the token there
    except ValueError:  # a host with an unclosed [, or a port that isn't a number from 0 to 65535
        return False
    return (u.scheme in ('http', 'https', 'git', 'ssh') and bool(u.hostname) and u.password is None
            and u.username in ((None, 'git') if u.scheme == 'ssh' else (None,)) and not u.query and not u.fragment)


def repo_list() -> str:
    """aws-repos.txt as the clones in LAB_REPOS on the lab host give it now: name|origin fetch URL|commit, sorted by
    name, with the commit the clone's HEAD is at (a fetch alone doesn't move it). A read that fails, lists no clone
    or ends without a newline, a line that isn't such a line or whose URL can't be published, and a name listed twice
    raise RepoListError, so that the list is never cut short, empty or unsafe."""
    try:
        p = subprocess.run(AWS + [f'python3 -c {shlex.quote(_LIST_CLONES)} {shlex.quote(LAB_REPOS)}'],
                           capture_output=True, timeout=120)
    except subprocess.TimeoutExpired as e:
        raise RepoListError(f'no answer in {e.timeout:g} s') from None
    if p.returncode:
        raise RepoListError(f'exit {p.returncode}')
    *lines, tail = p.stdout.decode('utf-8', 'replace').split('\n')
    if not lines:
        raise RepoListError('no clone listed')
    if tail:
        raise RepoListError('the list ends without a newline, so it may be cut short')
    rows = {}
    for n, line in enumerate(lines, 1):
        m = _CLONE_LINE.fullmatch(line)
        if not m:
            raise RepoListError(f'line {n} is not name|URL|commit')
        if not _public_url(m[2]):
            raise RepoListError(f'the origin URL of {m[1]} holds credentials or is not http(s), git or ssh')
        if m[1] in rows:
            raise RepoListError(f'{m[1]} is listed twice')
        rows[m[1]] = m.groups()
    return ''.join('|'.join(row) + '\n' for row in sorted(rows.values()))


def refresh_repo_list() -> None:
    """Rewrite REPOS_LIST from repo_list() when the list changed, through a temporary file and a rename so that a
    reader never sees part of one. When the lab host's list can't be used, the old one stays and one line says why."""
    try:
        data = repo_list().encode('utf-8')
    except RepoListError as e:
        print(f'could not regenerate {REPOS_LIST} from the lab host ({e}), so the export goes on with the old list')
        return
    if os.path.exists(REPOS_LIST):
        with open(REPOS_LIST, 'rb') as fh:
            if fh.read() == data:
                return
    tmp = f'{REPOS_LIST}.{os.getpid()}.tmp'
    try:
        with open(tmp, 'wb') as fh:
            fh.write(data)
        os.replace(tmp, REPOS_LIST)
    except OSError:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def omo_templates():
    """omo's auth.json with each key replaced by a named placeholder, and models.json cut to the models we route to."""
    auth = json.load(open(f'{HOME}/.omo/agent/auth.json', encoding='utf-8'))
    keys = {p: {'type': v['type'] if v.get('type') in ('api_key', 'oauth') else 'api_key',
                'key': '<' + re.sub(r'\W', '_', p).upper() + '_API_KEY>'} for p, v in auth.items()}
    refs = set()
    for cfg in (f'{HOME}/.omo/omo.jsonc', f'{HOME}/.omo/agent/settings.json', f'{HOME}/.omo/agent/refusal-fallback.json'):
        refs |= {r.split(':')[0] for r in re.findall(r'"([\w./:-]+)"', open(cfg, encoding='utf-8').read())}
    models = json.load(open(f'{HOME}/.omo/agent/models.json', encoding='utf-8'))
    for name, prov in models['providers'].items():
        if 'models' in prov:
            prov['models'] = [{k: v for k, v in m.items() if k != 'cost'} for m in prov['models']
                              if m['id'] in refs or f'{name}/{m["id"]}' in refs]
    return {'ops/omo/templates/auth.json.example': json.dumps(keys, indent=2) + '\n',
            'ops/omo/templates/models.json.example': json.dumps(models, indent=2) + '\n'}


def private_names():
    try:
        return [ln.strip() for ln in open(PRIVATE_NAMES_FILE, encoding='utf-8') if ln.strip() and not ln.startswith('#')]
    except OSError:
        return None


_ENTRY_START = re.compile(r'^(?:\s{0,3}(?:[-*+]|\d+\.)\s|#|\||[A-Z][A-Z_-]+:\s)')
# Wording of an entry that reports what someone wrote to us in private, not a rule that only mentions private mail: an
# answer given privately, off-list or in private, the adverb before or after its verb, or one given by private mail.
_PRIVATE_SOURCE = re.compile(r'(?i)\b(?:repl(?:ied|y)|answer(?:ed)?|wrote|said|asked|mailed)\s+(?:us\s+|me\s+|back\s+)?(?:privately|off-list|in private)\b'
                             r'|\bprivately\s+(?:repl(?:ied|y)|answer(?:ed)?|responded|wrote|said|told|asked|ruled|decided)\b'
                             r'|\b(?:repl(?:ied|y)|answer(?:ed)?|responded|wrote|said|told|asked|ruled|decided)\b[^.\n]{0,40}?'
                             r'\b(?:by|in|via)\s+(?:a\s+)?private\s+(?:e-?)?mails?\b'
                             r'|\bprivate(?:ly)?\s+(?:mail|e-?mail|reply|replies|message|answer|note)s?\s+(?:from|to)\b'
                             r'|\b(?:his|her|their|a|the)\s+private\s+(?:mail|e-?mail|reply|message|answer)s?\b|\boff-list\b')
# Security contacts answer in private: an entry that reports such an answer or ruling stays out, whoever on the team
# wrote it, also with an adverb before the verb (privately asked, later ruled). A contact named after "to" or "to the"
# is where we wrote, so "our report to security@... already said" stays.
_SECURITY_REPLY = re.compile(r'(?i)(?<!\bto\s)(?<!\bto\sthe\s)\bsecurity(?:@[\w.-]+|\s+team)\s+(?:(?:has|had|have|\w+ly|later|then|also|again|already|first)\s+){0,3}'
                             r'(?:replied|answered|responded|wrote|said|stated|told|asked|requested|confirmed|declined|acknowledged'
                             r'|ruled|decided|concluded|determined|judged|deemed|classified|rejected|refused|agreed)\b'
                             r'|(?=[\s\S]*\bsecurity@[\w.-]+)(?=[\s\S]*\b(?:replied|answered|acknowledged|responded|thanked|wrote back)\b)')
_COST_ACCOUNT = re.compile(r'(?i)\bUS(?:D|\$)\s?\d|\$\d{2,}|\$\d[.,]\d|\$\d\s*(?:/|per\b|extra|total|cost)|€\s?\d|\b\d[\d,.]*\s?(?:USD|EUR|€)'
                           r'|\bEUR\s?\d|cost-accounting|\binvoices?\b|suspended until|\bAuthFailure\b'
                           r'|\b(?:access\s+)?keys?\s+(?:is|are|was|were|stays?|remains?)\s+(?:refused|suspended|revoked)')
# Wording of an entry that says how someone gets into an account: the kind of token, password or key they use.
_ACCESS_DETAIL = re.compile(
    r"(?i)\b(?:their|his|her|my|our|your|the user'?s)\s+(?:[\w.-]+\s+){0,2}(?:access|accounts?|log-?ins?|sign-?ins?|credentials?)\b"
    r"[^.\n]{0,80}?\b(?:tokens?|PATs?|passwords?|passphrases?|2FA|MFA|TOTP|OTP|cookies?|ssh keys?|api keys?|access keys?|key files?)\b"
    r"|\btoken-only\b|\bpersonal access tokens?\b")
# Mail we sent to an address that public_scan.py doesn't count as public is private correspondence.
_MAILED_TO = re.compile(r'(?i)\b(?:mailed|e-?mailed|sent|reported|wrote|forwarded)\b[^.\n]{0,80}?\bto\s+<?([\w.+-]+@[\w-]+(?:\.[\w-]+)+)')


def _entries(text):
    """Split Markdown into entries: a list item, heading, table row or KEY: line, with its continuation lines."""
    out = []
    for line in text.splitlines(keepends=True):
        if not out or _ENTRY_START.match(line) or not line.strip() or not out[-1].strip():
            out.append(line)
        else:
            out[-1] += line
    return out


def drop_private(text, names):
    """Leave out entries that quote private mail or record mail to a private address, name someone we wrote to
    privately, or carry cost, account or account-access data."""
    head = ''
    if text.startswith('---\n') and '\n---\n' in text[3:]:
        end = text.index('\n---\n', 3) + 5
        head, text = text[:end], text[end:]
    name_rx = re.compile('|'.join(map(re.escape, names)), re.I) if names else None
    kept, dropped = [], 0
    for entry in _entries(text):
        if (_PRIVATE_SOURCE.search(entry) or _SECURITY_REPLY.search(entry) or (name_rx and name_rx.search(entry))
                or _COST_ACCOUNT.search(entry) or _ACCESS_DETAIL.search(entry)
                or any(not public_scan.public_mail(a.lower()) for a in _MAILED_TO.findall(entry))):
            dropped += 1
        else:
            kept.append(entry)
    return head + ''.join(kept), dropped


MEMORY_README = """# Memory snapshot of the orchestrator agent

These files are the omo memory that an orchestrator agent of this audit starts from. They hold the user's standing
instructions and boundaries (`system/human.md`, `system/boundaries.md`, `reference/past-user-instructions.md`), the
agreements and self-corrections the agent keeps (`system/agreements.md`, `system/self-aware.md`, `reference/self/`),
how the setup behaves in practice (`system/project.md`, `reference/omo-orchestration-facts.md`, `notes/facts/`), and
notes on maintainers taken from their public messages on GitHub, public list archives, the forum and the public status
room (`people/`). `ops/tools/ops_sync.py` refreshes the snapshot from the agent's memory repository on every run.

Left out, so that nothing private is published:

- entries that quote or record private mail or name someone we wrote to by private mail, and entries with cost,
  account or account-access data ({dropped} entries in all; the table below gives the count per file);
- the notes on {people_out} people whose notes come from private mail or from a source that isn't recorded;
- the time-boxed run state (`system/current-run.md`, `reference/runs/`), the cost and account notes
  (`reference/cost-accounting.md`) and one note on a finding.

A link written `[[path]]` can point to a file that was left out.

## Loading it into a new agent

omo keeps each agent's memory in a git repository, `~/.omo/memory/agents/<folder>-<hash>/repo`, named after the folder
the agent runs in. Start omo once in your project folder (here `~/sec`) so that it creates the repository, end the
session, then copy the four folders of this snapshot into it and commit:

    cd ~/.omo/memory/agents/<folder>-<hash>/repo
    cp -r /path/to/qubes-os-security-lab/ops/memory/system /path/to/qubes-os-security-lab/ops/memory/reference \\
          /path/to/qubes-os-security-lab/ops/memory/notes /path/to/qubes-os-security-lab/ops/memory/people .
    git add -A && git commit -m "Seed memory from the tracker snapshot"

The files under `system/` are shown to the agent at the start of every session. The rest is found by memory recall,
which `ops/omo/omo.jsonc` turns on (`memory.recall.enabled`). Before the first session, rewrite `system/human.md`
for the person the agent will work for: it is the agent's card of that person.

| File | Entries left out |
|---|---|
{rows}
"""


def memory_export(names):
    files, rows, dropped_all = {}, [], 0
    rels = list(MEMORY_FILES) + sorted(os.path.relpath(p, MEMORY) for p in glob.glob(f'{MEMORY}/notes/facts/*.md'))
    rels += sorted(os.path.relpath(p, MEMORY) for who in MEMORY_PEOPLE for p in glob.glob(f'{MEMORY}/people/{who}/*.md'))
    for rel in rels:
        src = os.path.join(MEMORY, rel)
        if os.path.isfile(src):
            text, dropped = drop_private(open(src, encoding='utf-8').read(), names)
            files['ops/memory/' + rel] = text
            rows.append(f'| `{rel}` | {dropped} |')
            dropped_all += dropped
    people_out = len({p.split('/')[-2] for p in glob.glob(f'{MEMORY}/people/*/') if p.split('/')[-2] not in MEMORY_PEOPLE})
    files['ops/memory/README.md'] = MEMORY_README.format(dropped=dropped_all, people_out=people_out, rows='\n'.join(rows))
    return files


def manifest(origin, also):
    """ops/FILES.md: for every published file, the machine and path it comes from and the other places it is installed."""
    out = [MANIFEST_TITLE, '',
           'Generated by `ops/tools/ops_sync.py` on every run. Each entry names the machine and path a file is copied from;',
           'put it back at that path when you rebuild the setup (`~` is the home folder of the user who runs the orchestrator).',
           'Files under `ops/hosts/<alias>/` keep the absolute path they have on that host. A file installed on several',
           'machines is published once, and its entry lists the other places it goes. See `ops/REPRODUCE.md` for the order.']
    last = None
    for path in sorted(origin):
        folder, name = path.rsplit('/', 1)
        if folder != last:
            out += ['', f'## {folder}/', ''] + ([FOLDER_NOTES[folder], ''] if folder in FOLDER_NOTES else [])
            last = folder
        extra = f'; also {", ".join(also[path])}' if also.get(path) else ''
        out.append(f'- `{name}`: {origin[path]}{extra}')
    return '\n'.join(out) + '\n'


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


# Reads public_scan.py's output on skills/ with its exit status in rc, and exits 0 only for a scan that finished (one
# whole summary line, more than 0 files) and found nothing but addresses, with the hit count, the hit lines and the
# exit status agreeing. A crash can exit 1 too, and a failed flush can lose hit lines.
SKILLS_GATE = r'''NF > 1 { lines++; if ($1 !~ /^(public-ipv[46]|email)$/) bad = 1 }
/^scanned [1-9][0-9]* text files under skills\/ at [^ ]+: [0-9]+ hits(, [0-9]+ binary files not read)?$/ {
    done++; match($0, /: [0-9]+ hits/); n = substr($0, RSTART + 2, RLENGTH - 7) + 0 }
END { exit !(rc <= 1 && done == 1 && !bad && n == lines && (rc == 1) == (n > 0)) }'''


def skills_gate(scan, out, reset):
    """Shell lines that scan skills/ into out and refuse the push, after reset, unless SKILLS_GATE accepts the scan."""
    return (f'rc=0; {scan} --path skills/ > {out} 2>&1 || rc=$?; '
            f"if ! awk -F '\\t' -v rc=$rc {shlex.quote(SKILLS_GATE)} {out}; then "
            f'cat {out}; echo PUBLIC-SCAN-FAIL skills/; {reset}; exit 4; fi; ')


def main():
    dry = '--dry-run' in sys.argv
    check = '--check' in sys.argv
    message = next((a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--message=')),
                   'ops: sync rules, skills, orchestration notes and tools for resuming')
    global _LAB_IPS
    _LAB_IPS = own_pattern()
    scanner = open(public_scan.__file__, encoding='utf-8').read()
    if scrub(scanner, 'ops/tools/public_scan.py') != scanner:
        raise SystemExit('scrub() would change public_scan.py, so its staged copy could not gate the push')
    names = private_names()
    if names is None:
        raise SystemExit(f'{PRIVATE_NAMES_FILE} is missing, so entries that quote private mail could be published')
    refresh_repo_list()
    out, origin, also, missing = {}, {}, {}, []

    def add(repo_path, text, src):
        if repo_path in PRIVATE_FILTERED:
            text = drop_private(text, names)[0]
        out[repo_path] = scrub(text, repo_path)
        origin[repo_path] = src
    for src, dst in FILES.items():
        if os.path.exists(src):
            add(dst, open(src, encoding='utf-8', errors='replace').read(), _where('workstation', src))
        else:
            missing.append(src)
    # Granted lane resumes (holds_step.py starts each once): a restarted orchestrator needs the open ones.
    for path in sorted(p for p in glob.glob(f'{HOME}/sec/ledger/resume-requests/*')
                       if not _is_backup(os.path.basename(p))):
        add('ops/state/resume-requests/' + os.path.basename(path), open(path, encoding='utf-8', errors='replace').read(),
            _where('workstation', path))
    by_text = {text: path for path, text in out.items()}
    for host, paths in REMOTE.items():
        for path, text in remote_files(host, paths, missing):
            dst = REMOTE_REPO_PATH.get((host, path), f'ops/hosts/{host}{path}')
            if dst.endswith('/.ssh/config.example'):
                text = ssh_example(text, f'{host}:{path}')
            same = by_text.get(scrub(text, dst))
            if same and dst.startswith('ops/hosts/'):
                also.setdefault(same, []).append(_where(host, path))
            else:
                add(dst, text, _where(host, path))
    add('ops/ssh-config.example', ssh_example(open(f'{HOME}/.ssh/config', encoding='utf-8').read()),
        'generated from the workstation `~/.ssh/config`')
    for dst, text in omo_templates().items():
        add(dst, text, 'generated from the workstation `' + dst.split('/')[-1].replace('.example', '') + '` in `~/.omo/agent/`')
    for dst, text in memory_export(names).items():
        add(dst, text, 'generated from the omo memory repository' if dst.endswith('README.md')
            else _where('workstation', MEMORY + dst[len('ops/memory'):]))
    add('ops/completion-2026-12-12/STATUS.md', status_md(), 'generated from the lane folders on aws')
    sb = secret_bundle()
    if sb:
        add('ops/secrets/README.md', SECRETS_README + ''.join(f'- `{n}`\n' for n in sb[1]), 'generated')
        origin['ops/secrets/resume-secrets.tar.gpg'] = 'generated (encrypted bundle of the credentials)'
    add('ops/FILES.md', manifest(origin, also), 'generated')
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode='w:gz') as tf:
        blobs = {p: t.encode('utf-8') for p, t in out.items()}
        if sb:
            blobs['ops/secrets/resume-secrets.tar.gpg'] = sb[0]
        for repo_path, data in blobs.items():
            ti = tarfile.TarInfo(repo_path)
            ti.size = len(data)
            ti.mtime = int(time.time())
            ti.mode = 0o755 if repo_path.endswith(('.py', '.sh')) or repo_path.startswith('ops/tools/bin/') else 0o644
            tf.addfile(ti, io.BytesIO(data))
    print(f'packed {len(blobs)} files; missing: {missing}')
    if dry:
        return
    lockf = open(TRACKER_LOCK, 'w')
    fcntl.flock(lockf, fcntl.LOCK_EX)
    try:
        reset = 'git reset -q --hard HEAD; git clean -fdq ops/ skills/'
        scan = f'python3 -B {STAGE}/ops/tools/public_scan.py --repo {TRK} --ref "$T"'
        cmd = (f'set -e; rm -rf {STAGE}; mkdir -p {STAGE}; tar -xzf - -C {STAGE}; cd {TRK}; '
               f'test -z "$(git status --short)" || {{ echo DIRTY; git status --short | head; exit 3; }}; '
               f'git fetch -q origin; git merge -q --ff-only origin/main; '
               f'mkdir -p ops skills; cp -r {STAGE}/ops/. ops/; cp -r {STAGE}/skills/. skills/; '
               f'git rm -q --ignore-unmatch -- {" ".join(REMOVE)} >/dev/null; '
               f'git add -A ops skills; T=$(git write-tree); '
               f'{scan} --path ops/ > {STAGE}/scan-ops.txt 2>&1 || '
               f'{{ cat {STAGE}/scan-ops.txt; echo PUBLIC-SCAN-FAIL ops/; {reset}; exit 4; }}; '
               + skills_gate(scan, f'{STAGE}/scan-skills.txt', reset) +
               f'grep -h "^scanned" {STAGE}/scan-ops.txt {STAGE}/scan-skills.txt; '
               f'git status --short | head -50')
        p = subprocess.run(AWS + [cmd], input=buf.getvalue(), capture_output=True, timeout=300)
        print(p.stdout.decode(errors='replace')[-3000:], p.stderr.decode(errors='replace')[-1000:])
        if p.returncode != 0:
            raise SystemExit('staging failed')
        if check:
            subprocess.run(AWS + [f'cd {TRK} && {reset}'], timeout=120)
            print('check only: staged and scanned on the lab host, then reset; nothing pushed')
            return
        env = dict(os.environ, TRACKER_LOCK_HELD='1')
        g = subprocess.run(['python3', os.path.join(ORCH, 'gate_push.py'), message],
                           env=env, capture_output=True, text=True, timeout=1200)
        print((g.stdout + g.stderr)[-1200:])
        if g.returncode != 0:
            subprocess.run(AWS + [f'cd {TRK} && git reset --hard HEAD && git clean -fd ops/ skills/'], timeout=120)
            raise SystemExit(f'gate_push failed (rc={g.returncode}); reset tracker clean')
    finally:
        fcntl.flock(lockf, fcntl.LOCK_UN)


if __name__ == '__main__':
    main()
