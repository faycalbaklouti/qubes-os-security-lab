A backup to a qube can hang if reading the source fails or if the user cancels it. On error, qubesd waits for the target's `qubes.Backup` service to exit before closing its input. A healthy target exits only when its input ends.

The first fix keeps only the existing wait after closing the target's input. qubesd still reports target errors.

A backup also hangs when a write fails while the send queue is full, for example when the target runs out of space. Once the sender fails, no space opens up for the error marker. The second fix queues the error marker in a task and cancels it if the sender fails. It reuses the helper that cancels the producer.

Qubes OS 4.3 is affected. Both fixes cherry-pick cleanly onto release4.3.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.53: backup of a running qube in a file pool to a qube]

[collapsed: With both fixes: the same]

[collapsed: Unit tests in TC_20_BackupTarget]

Fixes QubesOS/qubes-issues#9739

Written with AI assistance: a user reported the bug, and AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
