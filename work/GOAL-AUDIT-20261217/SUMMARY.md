# GOAL-AUDIT-20261217: summary

Status: done. This was a read-only audit of the 17 Dec goal's criteria against the state at 21:54 UTC. Nothing was fixed, queued, posted or published. The full record with paths and counts is AUDIT.md in this folder.

No criterion fully passes. The coverage work itself holds: the seven ranked gaps each have a finished review and a verifier of another model family, checked from the transcripts. What's open is follow-through: the map and table updates, one same-family verification, five queue items waiting for a judge, two missing clones, a refresh loop that stopped, and ops/ drift.

| Criterion | Result | Main open item | Next action |
|---|---|---|---|
| A1 | OPEN (small) | 3 active repositories (QubesOS mirrors `qubes-template-whonix` and `qubes-template-kicksecure`, Kicksecure `anon-connection-wizard`) have no PLAN.md line; 2.1 and 2.2 don't use the five ratings; section 7 is stale | add the three lines and a label mapping in the next map update |
| A2 | OPEN (map only) | all 7 ranked gaps pass cross-family; PLAN.md section 7 still says "running"; EXP-U70-ver STATUS says blocked, EXP-U67-ver has none | a map-update lane after ENTRY-GUI-AUDIO-ver finishes |
| A3 | OPEN | ENTRY-XEN FINDING-02 (`sec:low`, R4.4 `@releaseDomain`) has a Gemini finder and a Gemini verifier; the ENTRY-GUI-AUDIO verifier is running; EXP-U70-ver-NEW-01, EXP-U72-ver-N1, EXP-U71-N02 (cr2) and a VMDATA-ver note have no second family | a Claude or GPT verifier for FINDING-02; short Claude checks for the bug:low leftovers, or mark them unverified |
| A4 | OPEN | TABLE.md (19:40Z) misses EXP-U69-01 sent at 19:42Z, ENTRY-ADMINAPI L1 and ENTRY-XEN FINDING-02 (both `sec:low`) and the LX-01 addendum; EXP-U49-02 (issue and PR), EXP-U48-01, S16 and ENTRY-L1-WRITER sit in `items/` with no judge verdict | run judges on the five items; update TABLE.md; stop the stalled EXP-U67-01-MAIL-COUNCIL lane |
| A5 | OPEN (one part) | EXP-U36-06 (c) has no verdict; proof page and GPT verdict files are published | a GPT verdict on a 06 (c) rerun, or record it as no verdict |
| A6 | OPEN | `desktop-config-dist` and `icon-pack-dist` are not cloned; the refresh loop's last run was 08:59Z, so it never fetched linux-next in its new place | clone the two; check the workstation monitor and run `refresh_repos.sh` |
| B1 | OPEN | aws2 BRIEF.md and AGENTS.md edited at 21:12Z (amd1bm) aren't in ops/; `/root/setup.sh` unpublished; `ops/state/aws-repos.txt` lacks 57 clones | sync the workstation copies; add setup.sh with placeholders; regenerate the repo list in ops_sync.py |
| B2 | OPEN | REPRODUCE.md exists (264 lines), but no lane or record says which model wrote it; its clone step uses the stale repo list | record the writer from the workstation transcript, or have a Claude writer revise it and record that |

Corrections to earlier records found on the way:

- The 19:40 TABLE.md lists EXP-U48-01, EXP-U49-02 and S16 as "needs a writer lane". Their writer lanes are done, and the items have been in `items/` since 15:30Z and 16:42Z.
- PLAN.md 2.2 rates `desktop-config-dist` and `icon-pack-dist` as gaps, but they aren't in `/srv/qubes-lab/repos`. The 19:40 note's "all 18 security-relevant repositories are present" covers only the 2.1 table.
- The lab scripts `dom0-exec.py`, `boot-qubes-vm.sh`, `install-qubes-vm.sh`, `prep-qubes-iso.sh`, `screendump.py` and `run-static-analysis.sh` are published byte for byte under the tracker's top-level `scripts/`, not under `ops/`.

Limits: the workstation (orchestrator files, monitors, transcripts) can't be reached from aws2, so B1's workstation half and B2's provenance weren't checked. Verdicts were read from the lane records, not re-run. GitHub: 5 anonymous calls.

Files: AUDIT.md, SUMMARY.md, STATUS (this folder). Working files are on aws2 under `/srv/lanes/GOAL-AUDIT-20261217/scratch/`: `count_models.py`, `b1-result.tsv`, `orgs.json` and copies of the records read.

skills loaded: none. This lane wrote internal notes only, with no code, commit or public text, so the writing skills and style-check didn't apply.

## Model record

| Step | Model (from this lane's transcript: 39+ finished assistant messages, all `anthropic/claude-opus-5-5`, no fallback) |
|---|---|
| Reading records, transcript counts, GitHub org lists, file comparisons, AUDIT.md, SUMMARY.md | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
