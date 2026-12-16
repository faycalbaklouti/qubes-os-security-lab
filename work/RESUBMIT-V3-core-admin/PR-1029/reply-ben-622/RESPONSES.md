# RESPONSES: council RESUBMIT-V3-core-admin-PR-1029-reply-ben-622, round 1 (cut-only, reply)

Answers ben-grande's review comment 4947011327 (net.py line 622): "`detach_network` at the end. Does checking it here blocks switching netvm of any HVM?"
Facts and code check: Claude Opus 5.5 (FACTS.md, from the PR head 5d9c809f, qubes-vmm-xen-stubdom-linux 33cfacf rootfs/init and rootfs/qemu-ifdown, and the #1029 proof README). Text: Claude Fable 5.1 (prose_writer.py, `WRITER-OUT reply-622-draft.txt model=claude-fable-5-1`). Critic: openai/gpt-6.3-astra (cut and reader), another family. RESULT: clean.

- All 5 cuts were taken. The cut text is the reply. No fact was restored. The cut also replaced the writer's "on a running system" with "In a live test", which is more accurate (the run was on a nested Qubes OS 4.3.2 test system).
- One semicolon became a full stop for style-check S6. No words changed.
- Reader 2 (what goes wrong today is not stated): ben wrote the review on the PR, whose body states it. Nothing added.
- Reader 5 (a race between a netvm change during boot and DEVICE_DELETED; a failed xenstore read vs an empty directory): ben didn't ask. Recorded here, not added.
- Reader 6 skimmed "PV network drivers unplug the emulated card at boot." Kept: it is the reason PV-driver HVMs aren't blocked, which is ben's question.
- INFO W7 ("It") and S3 ("was refused") are low and left as they are.

style-check --kind reply --repo QubesOS/qubes-core-admin: 0 failures, 0 warnings (style-reply.txt).
