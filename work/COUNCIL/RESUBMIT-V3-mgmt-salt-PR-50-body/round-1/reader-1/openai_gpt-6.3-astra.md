1. A qube restored from an untrusted backup can impersonate a management DispVM and gain root access to another qube. The fix makes qubesctl create its own DispVM and refuse to proceed if the name is already taken.

2. Users who restore an untrusted backup in paranoid mode and later run qubesctl against an existing target qube are affected. The backup author can gain root access to that target and read its rendered pillar.

3. qubesctl requests a fresh DispVM before granting qrexec permissions or copying the pillar. A name collision stops processing for that target. Cleanup also removes a newly created DispVM that failed to start.

4. Creating a fresh DispVM lets qubesd enforce name uniqueness rather than trusting an existing qube by name. Keeping the fixed name preserves the documented debugging procedure.

5. I'd check that cleanup can only remove a DispVM created by the current run, including when two runs overlap. I'd also check whether interrupting startup leaves any temporary qrexec permissions behind and whether the documented recovery steps work in both running and halted states.

6. I would have skimmed these sentences:

   > `main` reused such a leftover.

   > After Ctrl-C early in the DispVM's start, kill() reports the DispVM as not started, and its removal fails once the start completes.

   > Propagating the error would replace SystemExit and hang qubesctl until SIGKILL.

7. Yes. I'd want to see the successful cross-qube access before the fix, the refusal afterward, and a normal management run. The cleanup behavior also warrants checking because a leftover DispVM now blocks subsequent runs.
