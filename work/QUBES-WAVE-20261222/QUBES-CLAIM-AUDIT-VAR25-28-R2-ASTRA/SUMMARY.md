# Local harness audit

All three recorded behaviors agree with the available pinned source. The verdicts apply to the component fixtures only. No harness was rerun and no live impact was assessed.

| Lead | Verdict | Tag | Finding |
|---|---|---|---|
| VAR-25 | confirmed-source | [bug:low] | Both text tests left partial new data beside prior metadata. Only r44 tested images. Seven “verbatim” lines combine fields. The getters did not return a source identity. |
| VAR-28 | confirmed-source | [bug:low] | Each pin recorded 12 empty responses, six unhandled callback exceptions and six ordinary validation messages. The client cannot distinguish reset from EOF or show latency. |
| VAR-03 | confirmed-source | ungraded | r44 checked the timer at request start. The short test slept for 3.2 seconds. The long test backdated a file. The UI was simulated. r43 is unknown because the checkout is absent. |

[Audit and line references](AUDIT.md) · [Verdicts](VERDICTS.tsv)
