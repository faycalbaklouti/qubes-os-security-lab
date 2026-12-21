# XV-048 summary

I reviewed the 8 leads that the Gemini finder lanes noted in the boot-class chunks X44-0375, X44-0385 to X44-0387, X43-0099 to X43-0101 and X43-0104 to X43-0106. XF44-0386, XF43-0099, XF43-0100 and XF43-0101 noted none. Every lead has a verdict line at the top of VERIFY.md.

None of the leads is a new guest-reachable defect with an effect on Xen, the host or another qube under the Qubes defaults. One repeats the RCU idle-window lead that XV-020 holds as needs-lab. Two are new code-notes, both reachable only from the host's own boot configuration and boot modules.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 1 | X44-0375-01 |
| code-note | 2 | X44-0385-01, X44-0387-01 |
| duplicate | 5 | X43-0104-01, X43-0104-02, X43-0105-01, X43-0105-02, X43-0106-01 |
| needs-lab | 0 | |
| confirmed-source | 0 | |

The five duplicates:

| Lead | Duplicate of | Earlier verdict | My reading |
|---|---|---|---|
| X43-0104-01 | X44-0190-02 | XV-020, needs-lab | needs-lab (the RCU idle window in r43's `mwait_idle()`) |
| X43-0104-02, X43-0105-01 | X44-0259-02 | XV-035, code-note; its verdict names this r43 write | code-note (patch 0627's after-boot write to `__ro_after_init` `preferred_states_mask`) |
| X43-0105-02 | X44-0326-04 | XV-043, under X44-0259-02; it covers the r43 call and `arat=0` | code-note (after-boot call into `__init` `hpet_broadcast_init()`) |
| X43-0106-01 | X44-0330-01 | XV-043; upstream fix a6bc1a68b0 | code-note (EDD padding, still unfixed in r43) |

VARIANTS.md adds no new location. All 7 non-refuted leads got one `similar` run and two `query` runs (X44-0385-01 got a second `similar`; X43-0104-02 shares X43-0105-01's), plus exact-pattern greps over both trees. The raw output is in XENIDX-RUNS.txt.

## What the orchestrator may want to act on

1. **X44-0385-01 is a new boot-time heap overrun.** Xen's boot framebuffer console allocates its per-row `line_len` array with the column count (`lfb.c:155`), then indexes and writes it by row. It is in r44, r43 and dev-qubes, and the fix is one word: `text_rows` instead of `text_columns`. It needs `console=vga` on a portrait display mode: an unusual one with the default font, or any portrait mode with `font=8x8`. The Qubes default is `console=none`, but the installer's EFI entry uses `console=vga`. This is a non-security finding from code analysis, so it belongs in a tracker note.
2. **X44-0387-01 is minor.** The early cpio parser uses a member name as a C string without checking for its NUL. Only dom0's own `/boot` supplies the input. One note covering boot-time parsers of trusted input, as XV-043 suggested for the firmware-table code-notes, would cover it too. XF44-0387 wrote that `ucode=scan` isn't a Qubes default, but it is (qubes-anaconda `qubesos.conf:56`), so this parser runs at every boot.
3. **The X44-0259-02 tracker note should cover both r43 faults of patch 0627.** These are the `preferred_states_mask` write with `preferred-cstates=` (r43-only, because upstream removed the option) and the `hpet_broadcast_init()` call with `arat=0`. Both need opt-in options, and only dom0 triggers them.
4. **r43 lacks the upstream EDD padding fix a6bc1a68b0.** R4.4 gets it with 4.22.1 (XV-043). I didn't check whether stable-4.19 has it.
5. **All ten ledgers were written in one go** (table below). Their leads and sampled rows held up, so this is a process finding, not missing review.

## Spot check and ledgers

All ten LEDGER.tsv files pass `ledger_check.py` (`OK <chunk> rows=<n>` for each). Every LEDGER.times file has one line per function, but all its times fall within 0 to 72 seconds, late in a session of 10 to 29 minutes:

| Lane | Rows | LEDGER.times span (UTC) | Session (started.at to last transcript write) |
|---|---:|---|---|
| XF44-0375 | 6 | 08:04:36 to 08:04:58 | 07:58:46 to 08:09:19 |
| XF44-0385 | 17 | 08:13:13 | 07:58:50 to 08:16:23 |
| XF44-0386 | 23 | 08:06:15 to 08:06:38 | 07:58:54 to 08:08:57 |
| XF44-0387 | 3 | 08:11:12 | 08:04:20 to 08:13:53 |
| XF43-0099 | 21 | 08:29:03 to 08:30:15 | 08:04:24 to 08:33:42 |
| XF43-0100 | 10 | 08:11:54 | 08:04:28 to 08:14:31 |
| XF43-0101 | 9 | 08:11:53 | 08:04:31 to 08:14:34 |
| XF43-0104 | 8 | 08:16:38 | 08:04:35 to 08:20:38 |
| XF43-0105 | 10 | 08:13:53 to 08:14:34 | 08:04:39 to 08:17:42 |
| XF43-0106 | 26 | 08:19:08 | 08:10:05 to 08:22:23 |

So each lane falls under the 6-row rule. But the ten ledgers hold only 2 `clean` rows in all, one in XF44-0385 (`vga_noop_puts`) and one in XF43-0100 (`place_ret`). Both were drawn and both held up. Every other non-lead row is `unreachable` or `not-built`.

In these boot chunks `unreachable` is the verdict that makes a reach claim, so I also re-reviewed `unreachable` rows, up to 3 rows per lane. They were drawn from each lane's `unreachable` rows with the same seed (`shuf -n <k> --random-source=<(yes 048)`). This goes beyond the letter of the brief. SPOTCHECK.tsv marks these rows "top-up row", so a count of clean samples can skip them. I didn't top up to 6.

| Rows | Re-reviewed | Agree |
|---|---:|---:|
| clean | 2 | 2 |
| unreachable (top-up) | 27 | 27 |

Every top-up row is `__init` boot code, a dom0-only runtime path, or inline code used only by those. Two rows carry small notes, neither of which changes a verdict. `parse_size_and_unit()` is resident, but all its built callers are `__init`. `mwait_idle_state_table_from_acpi()` can leak its table on a dom0-only error path, as its reviewer noted.

REDO.tsv has only its header. No sampled row is wrong and every ledger passes the gate, and my brief adds a lane only for a wrong sampled row. XV-043 had listed one-go ledgers in its REDO.tsv; I didn't.

## Model record

| Step | Model |
|---|---|
| First review (finder lanes) | Gemini only, from their `out.jsonl` on aws2: `gemini/gemini-4-neon` in eight lanes; XF44-0375 had 80 Neon and 20 `gemini/gemini-4-carbon` messages; XF43-0099 had 225 Carbon and 10 Neon |
| Reading the leads and the code, every verdict and its reasoning | `anthropic/claude-opus-5-5` (this lane) |
| Variant searches and review of their hits | `anthropic/claude-opus-5-5`; the search itself used xenidx's Qwen3-Embedding-0.6B index, a tool, not a reviewer |
| Spot checks, ledger gate and LEDGER.times checks | `anthropic/claude-opus-5-5` |
| Writing VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md | `anthropic/claude-opus-5-5` |

This lane's transcript, counted at 09:07Z, has 215 assistant messages, all `anthropic/claude-opus-5-5`, plus 4 memory-reflection records from the same model. No refusal fallback answered in it.

## Not done here

I prepared no patch, issue, comment or mail, so nothing was queued and there was no council or style-check run. No proof folder is needed. I ran no tests and wrote no test code.

## Files

- VERIFY.md: the 8 verdict lines, then the reasoning for each lead with file:line.
- VARIANTS.md: the searches and greps per lead, and their result (no new location).
- XENIDX-RUNS.txt: the raw output of the 21 xenidx runs.
- SPOTCHECK.tsv: the 29 re-reviewed rows.
- REDO.tsv: header only.
- STATUS.
