# Batch 5 audit

Four of the eleven entries support narrower source defects. None establishes a security boundary violation or a live Qubes failure. Five need live verification, one is a code note, and one repeats an earlier design review. No whole row was refuted. The count excludes the batch's already marked duplicate, #2.

| Source finding | R4.4 | R4.3 | Triage |
|---|---|---|---|
| #7: A saved auto-cleanup disposable can fail property reload after copying an explicit reboot allowance. | Yes | Property absent | [bug:mid] |
| #8: Advertised feature names can fall outside the Admin API argument alphabet. | Yes | No equivalent rejection | [bug:low] |
| #9b: A VM backup monitor waits for exit before draining the child's stderr pipe. | Yes | Yes | [bug:mid] |
| #10a: The agent connection deadline ends before the greeting completes. | Yes | Yes | [bug:low] |

Do not carry over the batch's R4.3 feature-removal claim. Its test calls the abstract API class, which lacks that method. The R4.3 exception would also occur with a valid name. The device test in #12b replaces the lookup that checks identity after a conflict prompt. It records calls to a stub, not attachments.

The Windows provisioning case (#5) already appears in the tracker's reviewed design notes. The reconnect behavior (#10b) already appears in advisory 25. It does not count as another duplicate row because #10a is distinct. The memory-balancing test (#6) sums mocked sleeps, not real lock time.

The open questions are target-side behavior (#1), actual event delivery (#3), caller-visible template classification (#4), GUI and policy service impact (#11), and preload recovery and visible prompt concurrency (#12). No harness was rerun and no live hosts were used.

[AUDIT.md](AUDIT.md) gives the source references, fixture limitations and duplicate checks. [VERDICTS.tsv](VERDICTS.tsv) contains one row for each original entry, keeping paired IDs together.
