The queue and retry watcher now hold code writers and mail judges when both writer routes are down. They spend no attempts while waiting. Only explicit prose jobs can switch providers to keep writing.

The gate probes both routes with OMO 5.1.160. A down report expires after 1,800 seconds. Verifiers on the affected provider wait rather than risk using the finder's family. Other providers can still start work.

Docs refresh sets both writer markers. The guard rejects Google models for both writer types. The publisher still requires a clean prose review and recognizes the retired model only for historical credits.

```
writer only:  claude-opus-5-5 (direct, gateway), claude-fable-5-2 (gateway fallback)
prose-writer: claude-opus-5-5, gpt-6.3-astra, gpt-6.2-sol
outage start for prose: openai/gpt-6.2-sol high
retired: claude-fable-5-1
```

## Verification

All six shell scripts passed `bash -n`. All 134 tests passed in 1.51 seconds. The original 80 tests passed before the update. With the expanded suite, the original scripts failed 35 tests and passed 99.

The tests ran the scripts in temporary directories with local substitutes for SSH, SCP, model probes and RPC. The runner lacks the authorship checker, so I mounted a copy from the tracker privately for test collection. I didn't contact providers, publish or install anything.

`test-output.txt` contains the commands and full results. `PATCH.diff` passed a dry run against `src/`. I verified the uploaded files by SHA-256. ShellCheck reports six existing warnings and no new diagnostics. The changed Python files passed the programming checks. The unchanged parts suite has two existing bare dictionary annotations.

## Review

Independent review is pending before installation. The transcript shows no model switch.

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, programming, omo-relay, bun, coding-agent-sessions 2026-12-22 11:53:49 UTC

Models used: source analysis, internal tooling, tests, verification, self-review and summary by GPT 6.3 Astra.
