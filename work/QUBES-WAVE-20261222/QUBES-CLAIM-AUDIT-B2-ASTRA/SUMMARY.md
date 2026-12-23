# Batch 2 evidence review

done: 11/11 audited (2 confirmed-source, 3 needs-live, 2 code-note, 4 duplicate, 0 refuted)

Two findings hold at source level. On r44, a deferred template change can save incomplete volume settings during load. On both branches, the backup summary filters the unselected list but not the selected rows or total. The fixture supplied the visibility list, so it does not establish unauthorized access.

Four entries repeat known mechanisms: dotted provider names (ADV:11 and phase one M2), unpacker cleanup (ADV:41), viewer waiting (qubes-issues#11269 in the tracker) and both QubesDB reports (phase one, sections 4 and 6). The image cleanup subclaim also repeats ADV:12 and phase one F10.

The resize, image conversion and microphone reports need live evidence for their claimed effects. The USB check and tar-writer measurements remain code notes. No supplied log establishes a new security boundary violation. A rejected impact claim does not refute every observation in a grouped row.

This was a read-only comparison of pinned source trees, archived tracker records and existing scripts and logs, not a fresh harness run or a live Qubes test. Release fields in `VERDICTS.tsv` describe the narrow source behavior, not installed-system exposure. See `AUDIT.md` for line references and fixture limitations.
