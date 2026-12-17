1. The proof shows that limiting a GUI qube's global administrative permissions still leaves it with local write access to itself and the qubes it displays. On Qubes OS 4.3.2, that access was enough to save assignments of dom0's PCI devices. The tests demonstrated persistent configuration changes, not actual hardware access.

2. Users who omit `admin-global-permissions` or set it to `ro` can still have a compromised GUI qube change device assignments for the qubes it displays. The default `rwx` configuration grants full control intentionally.

3. Not stated. Moving the two policy entries to `admin-local-ro` was a control experiment, not a proposed fix.

4. Not stated for a fix. The control experiment isolates the effect of the local permissions and shows why simply making them read-only would also prevent legitimate shutdown requests.

5. I'd ask which operations a limited GUI qube must retain, particularly starting and shutting down displayed qubes. I'd want a proposed fix tested with a real GUI session, including normal use and a subsequent Salt run. I'd also confirm whether the intended restrictions apply equally to the omitted key and `ro`.

6. I would have skimmed the long command transcripts after reading the results table. I would have skipped these sentences:

   - “The log keeps their original names.”
   - “Only the qube names differ.”
   - “The excerpts use `test-gui` and `work` again.”
   - “KSM was off.”
   - “The second run's log ends with the same cleanup checks.”
   - “It runs [step1.sh](scripts/step1.sh), [step2.sh](scripts/step2.sh), [step3.sh](scripts/step3.sh) and [step4.sh](scripts/step4.sh), the four steps of the issue with the qube names of the shared system.”

7. There is no collapsed “Testing and verification” section on this page. I'd open one if it contained the results table and test limitations. Those tell me what was actually demonstrated and which questions remain before considering a fix.
