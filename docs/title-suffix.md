# Title suffix convention

Every issue and pull request title from this audit ends with a `[kind:priority]` tag. Maintainers can label items from the title alone, by hand or with the workflow below.

| Kind | Meaning |
|---|---|
| `bug` | Functional or reliability bug, or hardening with no demonstrated security impact |
| `sec` | Security impact demonstrated under the project's threat model |
| `perf` | Performance |
| `feat` | Feature or design request |

| Priority | Meaning | Label on qubes-issues |
|---|---|---|
| `low` | Minor | `P: minor` |
| `mid` | Normal | `P: default` |
| `high` | Important | `P: major` |

We never claim critical or blocker.

Examples:

```text
qrexec-daemon: exits on a 4.5 KB service argument [bug:low]
qrexec-agent: stop waking up every second when idle [perf:mid]
```

Regular expression: `\[(bug|sec|perf|feat):(low|mid|high)\]$`

On QubesOS/qubes-issues, `bug:low`, `sec:low` and `perf:low` reports use the "Minor bug report" template, which sets `P: minor`. Other reports of those kinds use "Bug report", and feature requests use "Feature request" at any priority.

## Labeling workflow for maintainers

This GitHub Actions workflow labels our issues and pull requests with tagged titles. It sets the tagged priority and removes all other `P: ` labels, including those set by hand. For `perf` it also adds `performance`.

The workflow never checks out code, so `pull_request_target` is safe here. Adjust `AUTHORS` and the label names to the repository.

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

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
