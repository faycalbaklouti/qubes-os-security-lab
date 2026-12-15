# Wiring patches

Each patch adds one line that points a rule file at the new skills. None of them restates a skill. All were made with `diff -u` against the copies on the lane host aws2 (`/srv/lanes/rules/*.md`, `/srv/lanes/AGENTS.md`, `/root/.omo/agent/AGENTS.md`, synced 14 Dec 05:51 UTC) and the lab's `JUDGE-QUEUE/README.md`. Each was checked with `patch -p1 --dry-run` on those copies. Apply them with `patch -p1` from the directory that holds the file under the name in the patch header. If the orchestrator's copy has changed since 05:51, a hunk may need fuzz. Each patch inserts a single line, so applying it by hand is trivial.

| Patch | Target on the orchestrator's workstation | Line added |
|---|---|---|
| `CLARITY-RULES.patch` | `/tmp/opencode/completion-20261212/CLARITY-RULES.md` (tracker `ops/completion-2026-12-12/`) | load `qubes-description-quality`, run D6 (and C8 on PRs) |
| `REVIEW-RULES.patch` | `/tmp/opencode/completion-20261212/REVIEW-RULES.md` | C6, C8, D5.2, D6 |
| `PROOF-RULES.patch` | `/tmp/opencode/completion-20261212/PROOF-RULES.md` | C4, D2.6 |
| `KIT-RULES.patch` | `/tmp/opencode/completion-20261212/KIT-RULES.md` | both skills, C8 and D6 before queueing |
| `ISSUE-FIX-RULES.patch` | `/tmp/opencode/completion-20261212/ISSUE-FIX-RULES.md` | both skills, C8 and D6 before queueing |
| `EXP-RULES.patch` | `/tmp/opencode/completion-20261212/EXP-RULES.md` | D3, D4 for write-ups; code skill for patches |
| `BRIEF.patch` | `/tmp/opencode/completion-20261212/BRIEF.md`, section "Independent clarity judgement" | both skills for every public item |
| `JUDGE-QUEUE-README.patch` | `aws:/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/README.md`, step 3 (the judges' rules) | C8 on PRs, D6 on every text |
| `global-AGENTS.patch` | `~/.config/opencode/AGENTS.md` (= `~/.omo/agent/AGENTS.md`), "Required Skills" | load both skills before any patch, PR or issue |
| `workspace-AGENTS.patch` | `/home/user/AGENTS.md` (lane copy `/srv/lanes/AGENTS.md`), section 6 | patches and texts follow the two skills |

`optional-reconcile-traces-and-limits.patch` is different: it needs the user's approval. It rewrites two user rules of 12 Dec, "full test traces in every PR description" and "no arbitrary size limits", in global AGENTS.md 6a, workspace AGENTS.md section 3 and BRIEF.md. With it, complete traces live in the proof folder and are linked, the PR folds at most two decisive excerpts, and the visible text keeps the skill's hard limits. Without it, the new skills and these rules contradict each other on trace volume, and agents will keep pasting full traces. SUMMARY.md explains why.

The proposed edits to the two existing skills are in `../skill-patches/` (apply `*-1-steer.patch` first, then the optional `*-2-trim-copied-rules.patch`).
