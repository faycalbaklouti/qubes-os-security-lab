# Memory snapshot of the orchestrator agent

These files are the omo memory that an orchestrator agent of this audit starts from. They hold the user's standing
instructions and boundaries (`system/human.md`, `system/boundaries.md`, `reference/past-user-instructions.md`), the
agreements and self-corrections the agent keeps (`system/agreements.md`, `system/self-aware.md`, `reference/self/`),
how the setup behaves in practice (`system/project.md`, `reference/omo-orchestration-facts.md`, `notes/facts/`), and
notes on maintainers taken from their public messages on GitHub, public list archives, the forum and the public status
room (`people/`). `ops/tools/ops_sync.py` refreshes the snapshot from the agent's memory repository on every run.

Left out, so that nothing private is published:

- entries that quote or record private mail or name someone we wrote to by private mail, and entries with cost,
  account or account-access data (56 entries in all; the table below gives the count per file);
- the notes on 12 people whose notes come from private mail or from a source that isn't recorded;
- the time-boxed run state (`system/current-run.md`, `reference/runs/`), the cost and account notes
  (`reference/cost-accounting.md`) and one note on a finding.

A link written `[[path]]` can point to a file that was left out.

## Loading it into a new agent

omo keeps each agent's memory in a git repository, `~/.omo/memory/agents/<folder>-<hash>/repo`, named after the folder
the agent runs in. Start omo once in your project folder (here `~/sec`) so that it creates the repository, end the
session, then copy the four folders of this snapshot into it and commit:

    cd ~/.omo/memory/agents/<folder>-<hash>/repo
    cp -r /path/to/qubes-os-security-lab/ops/memory/system /path/to/qubes-os-security-lab/ops/memory/reference \
          /path/to/qubes-os-security-lab/ops/memory/notes /path/to/qubes-os-security-lab/ops/memory/people .
    git add -A && git commit -m "Seed memory from the tracker snapshot"

The files under `system/` are shown to the agent at the start of every session. The rest is found by memory recall,
which `ops/omo/omo.jsonc` turns on (`memory.recall.enabled`). Before the first session, rewrite `system/human.md`
for the person the agent will work for: it is the agent's card of that person.

| File | Entries left out |
|---|---|
| `system/human.md` | 0 |
| `system/boundaries.md` | 0 |
| `system/agreements.md` | 0 |
| `system/self-aware.md` | 0 |
| `system/project.md` | 0 |
| `reference/past-user-instructions.md` | 1 |
| `reference/omo-orchestration-facts.md` | 8 |
| `reference/self/observations.md` | 5 |
| `reference/self/ARCHIVE.md` | 0 |
| `notes/facts/2026-12.md` | 37 |
| `notes/facts/2027-01.md` | 0 |
| `notes/facts/core-admin-test-recipes.md` | 0 |
| `notes/facts/exp-u27-ver-operational-facts.md` | 0 |
| `notes/facts/lab-speed-and-shared-lab-recipes.md` | 2 |
| `notes/facts/linux-dco-known-identity.md` | 0 |
| `notes/facts/public-ops-publishing.md` | 1 |
| `notes/facts/security-impact-evidence-gate.md` | 0 |
| `notes/facts/upstream-delta-method.md` | 0 |
| `notes/facts/upstream-screenshot-evidence.md` | 0 |
| `people/arkenoi/card.md` | 0 |
| `people/arkenoi/observations.md` | 0 |
| `people/ben-grande/card.md` | 0 |
| `people/ben-grande/observations.md` | 0 |
| `people/emanruse/card.md` | 0 |
| `people/emanruse/observations.md` | 0 |
| `people/fepitre/card.md` | 0 |
| `people/fepitre/observations.md` | 0 |
| `people/human/observations.md` | 1 |
| `people/marmarek/card.md` | 0 |
| `people/marmarek/observations.md` | 0 |
| `people/marmarta/card.md` | 0 |
| `people/marmarta/observations.md` | 0 |
| `people/palainp/card.md` | 0 |
| `people/palainp/observations.md` | 0 |
| `people/parulin/card.md` | 0 |
| `people/parulin/observations.md` | 0 |
| `people/reynir/card.md` | 0 |
| `people/reynir/observations.md` | 0 |
| `people/stefano-stabellini/card.md` | 1 |
| `people/stefano-stabellini/observations.md` | 0 |
| `people/uberfubar/card.md` | 0 |
| `people/uberfubar/observations.md` | 0 |
