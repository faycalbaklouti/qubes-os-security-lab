A compromised GUI domain controls the calls that policy grants it for the qubes carrying its `guivm-<name>` tag. A disposable whose disposable template uses dom0's GUI, or no GUI qube, should be outside that reach, but it carries the GUI domain's tag too when the GUI domain is the system default GUI qube, which is opt-in. I reproduced it on Qubes OS 4.3.2 with one grant of the form the GUI domain setup ships: the GUI qube's `admin.vm.List` on such a disposable was answered without this change and refused with it.

A new disposable keeps the `guivm-*` or `audiovm-*` tag of the system default when its disposable template uses another GUI or audio qube, or none, so policy rules for that tag match the disposable. The GUI and audio extensions set these tags on `domain-init`. A new disposable copies its disposable template's properties afterwards with `clone_properties()`, which fires no `property-set` event, so the tags are never updated.

Both extensions now handle `clone-properties` and call the function that already sets the tag. The audio extension doesn't touch QubesDB at that point, as on `domain-init`, because the qube isn't running yet.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 built from main without this change, with it, and without it again, for an unnamed and a named disposable. Without the change the disposables carried the default's tags next to their own, and with it only their own. A qube set as the system default GUI qube, with one policy line of the shipped form for `admin.vm.List`, could list such a disposable without the change and was refused with it. Disposables on the default GUI and audio qube kept their tags, `qvm-run --dispvm` worked, and the two new unit tests fail without the fix and pass with it. The test GUI qube was an ordinary qube, the other calls the shipped GUI domain policy grants for the same tag weren't tested, and the logs are on the [proof page](PROOF_URL).

</details>

<details><summary>Without this change: a disposable template on test-gui, then one on dom0's GUI while test-gui is the system default</summary>

```text
    disp3329: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui 
    disp4124: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp4124 admin.vm.List -> 0|disp4124 class=DispVM state=Halted uuid=19ddb2a5-6df3-4998-aa80-6ca074439432  [exit 0] (try 3)
```

</details>

<details><summary>With this change: the same two cases</summary>

```text
    disp3960: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
    disp3149: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
    in test-gui: qrexec-client-vm disp3149 admin.vm.List -> Request refused  [exit 126] (try 3)
```

</details>

<details><summary>Unit tests test_120 and test_121 in qubes/tests/app.py</summary>

```text
main's code with the final tests:
2 failed, 60 deselected, 3 warnings in 0.53s
the final tree:
2 passed, 60 deselected, 3 warnings in 0.56s
the final tree with the fix commit reverted:
2 failed, 60 deselected, 3 warnings in 0.64s
```

</details>

Fixes QubesOS/qubes-issues#11371
