# qubes-issues templates, verbatim, with the budget for each part

Source: https://github.com/QubesOS/qubes-issues/tree/main/.github/ISSUE_TEMPLATE (read 14 Dec 2026). Create issues through GraphQL `createIssue` with `issueTemplate` set to the template's `name` (see `qubes-maintainer-review` 0b.13), so GitHub applies the labels and type below. The body we send replaces the template text, so it starts directly with the first heading. The template's first line is a link, "How to file a helpful issue", which may be left out.

## Bug report (Markdown template): `bug-report.md`

Front matter: `labels: ['P: default', 'needs diagnosis']`, `type: 'bug'`. Use it for bugs the priority judge rates `:mid` or `:high`.

    ### Qubes OS release

    ### Brief summary

    ### Steps to reproduce

    ### Expected behavior

    ### Actual behavior

    ### Additional information

## Minor bug report (Markdown template): `bug-report-minor.md`

Same six headings. Front matter: `labels: ['P: minor', 'needs diagnosis']`, `type: 'bug'`. Use it for bugs the judge rates `:low`. marmarek added it for minor issues found by AI agents.

## Feature request (Markdown template): `feature-request.md`

Front matter: `labels: 'P: default'`, `type: 'feature'`.

    ### The problem you're addressing (if any)

    ### The solution you'd like

    ### The value to a user and who that user might be

    ### Completion criteria checklist

    (This section is for developer use only. Please do not modify it.)

Leave the last heading and its line exactly as they are.

## What the fillable forms ask for (`bug-report.yml`, `feature-request.yml`)

Where the Markdown templates are blank, the forms describe each field. These descriptions set the tone:

| Field | The form's own description |
|---|---|
| Qubes OS release | Which supported release(s) the bug affects |
| Brief summary | "Please briefly describe the problem." |
| Steps to reproduce | "Please list the steps required to reproduce this bug." (numbered 1, 2, 3) |
| Expected behavior | "After performing the steps above, what did you expect to happen?" |
| Actual behavior | "After performing the steps above, what actually happened instead?" |
| Additional information | "any additional information you believe will help us diagnose and fix this bug" |
| Feature: value | "Who would benefit from this, and how would they benefit?" |

## Budget per heading (from SKILL D3.4)

| Heading | Limit | Typical content |
|---|---|---|
| Qubes OS release | 1 line | `Qubes OS 4.3.2 (qubes-core-dom0 4.3.53-1)`. The code is the same on `main`. |
| Brief summary | 3 sentences, 60 words, plus the security-grounds paragraph (70 words) for `sec` | What breaks, for whom, when |
| Steps to reproduce | 8 numbered steps, one script of 15 lines or fewer | From a default install, generic qube names |
| Expected behavior | 1-2 sentences | The observable a user expects |
| Actual behavior | 1-2 sentences, 6 verbatim lines | The observable we saw, verbatim |
| Additional information | 80 words, 1 fold | Cause pointer (permalink), PR link, affected releases, the one limitation |
| Whole visible text | target 200, limit 300 | |

## Other repositories

Use the repository's own template when it has one (`.github/ISSUE_TEMPLATE/`). Without a template, write the same parts as short paragraphs in this order: what breaks, how to see it, what was expected, what happened, pointer and fix. Keep the 300-word limit. The `[<kind>:<priority>]` title suffix belongs on every issue and PR title in every project (AGENTS.md 7b, `qubes-code-quality` C5.1), never in commit subjects.
