# qubes-issues templates, verbatim, with the typical size of each part

Source: https://github.com/QubesOS/qubes-issues/tree/main/.github/ISSUE_TEMPLATE (read 14 Dec 2026). Create issues through GraphQL `createIssue` with `issueTemplate` set to the template's `name` (see `qubes-maintainer-review` 0b.13), so GitHub applies the labels and type below. The body we send replaces the template text, so it starts directly with the first heading. The template's first line is a link, "How to file a helpful issue", which may be left out.

## Bug report (Markdown template): `bug-report.md`

Front matter: `labels: ['P: default', 'needs diagnosis']`, `type: 'bug'`. Use it for reports the priority judge rates `:mid` or `:high`, bugs and security reports alike.

    ### Qubes OS release

    ### Brief summary

    ### Steps to reproduce

    ### Expected behavior

    ### Actual behavior

    ### Additional information

## Minor bug report (Markdown template): `bug-report-minor.md`

Same six headings. Front matter: `labels: ['P: minor', 'needs diagnosis']`, `type: 'bug'`. Use it for every report the judge rates `:low` except a feature request: `bug:low`, `sec:low` and `perf:low`. marmarek added it for minor issues found by AI agents. The template must match the tag when we file: on 13 Dec he moved 20 of our low-tagged reports from `P: default` to `P: minor` by hand (user, 18 Dec).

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

## Typical size per heading (reference, not a gate)

Human bug reports since the Markdown template (20 Mar 2025), median words with the 75th percentile in brackets, and the same for human reports fixed within 30 days ([issues-qubes.md](issues-qubes.md) section 4). A draft well past these gets a second D0 pass.

| Heading | Human reports | Fixed within 30 days | Typical content |
|---|---|---|---|
| Qubes OS release | 4 words | 4 | `R4.3` plus the package version the bug lives in (`qubes-core-dom0 4.3.53-1`) |
| Brief summary | 36 (64) | 33 (50) | What the user sees, for whom, when; a `sec` item opens with its security grounds (D4.1) |
| Steps to reproduce | 24 (40) | 22 (35) | Numbered, one action each, from something the reader can create |
| Expected behavior | 9 (17) | 6 (14) | One observable; a design rule names its source |
| Actual behavior | 11 (25) | 8 (21) | One or two sentences plus the decisive verbatim lines |
| Additional information | 33 (64) | 32 (69) | Cause pointer (permalink), PR link, affected releases, the one limitation; one fold for the observed trace |
| Whole visible text | 144 (225) | 133 | |

## Other repositories

Use the repository's own template when it has one (`.github/ISSUE_TEMPLATE/`). Without a template, write the same parts as short paragraphs in this order: what breaks, how to see it, what was expected, what happened, pointer and fix. Aim at the sizes above. The `[<kind>:<priority>]` title suffix belongs on every issue and PR title in every project (AGENTS.md 7b, `qubes-code-quality` C5.1), never in commit subjects. Every issue body ends with the `Models used:` line and, on QubesOS, Whonix and Kicksecure, `Written with AI assistance.` (SKILL.md D2.1).
