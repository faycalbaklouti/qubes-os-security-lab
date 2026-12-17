1. The December 17 Qubes 4.3 update run exposed a version mismatch between dom0 and the backup restore client in Debian and Whonix templates. Fedora already has the matching client update and passes the restore test. None of the author's backup PRs has merged.

2. Restores in disposable qubes using the affected Debian and Whonix templates try to set a tag that dom0 now protects. The restored qubes lack their backup origin tag, and `qvm-backup-restore` exits with status 1.

3. Client version 4.3.36 skips automatically managed tags when restoring or cloning qubes. The reply proposes building that version for Debian so the affected templates receive it.

4. The newer client already accounts for dom0's stricter tag handling, and the Fedora test passes with it.

5. I'd rerun the three failing tests with 4.3.36 on the same templates and dom0 version. I'd check that the restore exits successfully and the restored qubes have their expected backup origin tags.

6. “That refusal comes from fepitre's "gui: refuse guivm loops, protect guivm, audiovm and relayvm tags", which reached release4.3 on 12 Dec.”

7. There is no “Testing and verification” section. I'd open one to see whether updating the client alone fixes all three failures. The Fedora result supports the diagnosis but doesn't establish that yet.
