# Title suffix convention

Every issue and PR from this audit ends its title with a short tag such as `[bug:low]`, so a maintainer can label
our items from the title alone, by hand or with a small workflow.

| Part | Value | Meaning |
|---|---|---|
| kind | `bug` | functional or reliability bug, or hardening with no demonstrated security impact |
| | `sec` | security impact demonstrated under the project's threat model |
| | `perf` | performance |
| | `feat` | feature or design request |
| priority | `low` | minor; on qubes-issues `P: minor` |
| | `mid` | normal; on qubes-issues `P: default` |
| | `high` | important; on qubes-issues `P: major` (we never claim critical or blocker) |

Examples:

    qrexec-daemon: exits on a 4.5 KB service argument [bug:low]
    qrexec-agent: stop waking up every second when idle [perf:mid]

Pattern: `\[(bug|sec|perf|feat):(low|mid|high)\]$`

On QubesOS/qubes-issues the template agrees with the tag: `:low` bugs are filed with the "Minor bug report"
template (`P: minor`), other bugs with "Bug report", and `feat` with "Feature request".

## Labeling workflow for maintainers

A GitHub Actions workflow that applies the matching labels when one of our titles carries the tag. It only adds
labels and never checks out code, so `pull_request_target` is safe here. Adjust `AUTHORS` and the label names to
the repository.

```yaml
name: label-from-title-suffix
on:
  issues: {types: [opened, edited]}
  pull_request_target: {types: [opened, edited]}
permissions: {issues: write, pull-requests: write}
jobs:
  label:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/github-script@v7
        with:
          script: |
            const AUTHORS = ['faycalbaklouti'];
            const item = context.payload.issue || context.payload.pull_request;
            if (!AUTHORS.includes(item.user.login)) return;
            const m = /\[(bug|sec|perf|feat):(low|mid|high)\]$/.exec(item.title);
            if (!m) return;
            const prio = {low: 'P: minor', mid: 'P: default', high: 'P: major'}[m[2]];
            const kind = {perf: 'performance'}[m[1]];
            const ref = {...context.repo, issue_number: item.number};
            for (const l of item.labels.map(l => l.name))
              if (l.startsWith('P: ') && l !== prio)
                await github.rest.issues.removeLabel({...ref, name: l});
            await github.rest.issues.addLabels({...ref, labels: [prio, kind].filter(Boolean)});
```
