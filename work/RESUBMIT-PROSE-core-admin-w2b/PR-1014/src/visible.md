A disposable keeps the GUI and audio tags of the system default when its disposable template uses another GUI or audio qube, or none. With sys-gui as the default GUI qube, such a disposable still carries `guivm-sys-gui`, and policy rules written for that tag can match it. With everything on dom0, as on a default installation, the extra tag names dom0.

The GUI and audio extensions set these tags on `domain-init`. A new disposable copies the properties of its disposable template afterwards with `clone_properties()`, which fires no `property-set` event. Both extensions now handle `clone-properties` and call the function that already sets the tag.

I tested it on Qubes OS 4.3.2 with `qubes-core-dom0` built from `main`, in three runs: without the commit, with it, and without it again ([test record](PROOF_URL)). The build used an earlier `main` whose two changed files are identical to the base of this branch. An ordinary qube, `test-gui`, stood in for a GUI domain, and one line of the form that the GUI domain setup ships stood in for its policy: `admin.vm.List * test-gui @tag:guivm-test-gui allow target=dom0`. The tags of the new disposables:

| Disposable template | System default | Without the commit | With the commit |
|---|---|---|---|
| GUI and audio on `test-gui` | dom0 | `audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui` | `audiovm-test-gui guivm-test-gui` |
| GUI on dom0 | GUI on `test-gui` | `audiovm-dom0 guivm-dom0 guivm-test-gui` | `audiovm-dom0 guivm-dom0` |
| no GUI qube | GUI on `test-gui` | `audiovm-dom0 guivm-test-gui` | `audiovm-dom0` |

In the last two rows, `test-gui` could read the disposable with `admin.vm.List` without the commit, and the call was refused with it. The test checks the tags and this one policy decision, not windows or sound. Qubes OS 4.3 has the same bug, and the commit cherry-picks onto `release4.3` without a conflict. The two new unit tests fail without the fix and pass with it on both branches. A disposable created with its own `guivm` still also gets the tag of its disposable template, because all tags of the template are copied afterwards. That path is unchanged.
