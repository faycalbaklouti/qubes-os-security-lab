# Internal follow-up notes for #484

The scope of this draft is the Log Viewer writer. The following observations from the original decision are outside that scope. None has a separate live test in this lane.

| Observation | Evidence | Disposition |
| --- | --- | --- |
| The daemon and the clipboard widget treat older metadata differently. Changing the reader would affect other writers and must preserve the ordering of clipboard operations. | `EVIDENCE.md`, `qubes-gui-daemon` and `qubes-desktop-linux-manager` sections | No reader change in the draft. |
| Global Config and the updater use a separate writer. | `EVIDENCE.md`, `gtk_utils.copy_to_global_clipboard()` | Already tracked in QubesOS/qubes-desktop-linux-manager#365. |
| An error while writing opens a modal dialog before the lock is released. Another copy would wait while the dialog is open. | `qubesmanager/clipboard.py`, `copy_text_to_qubes_clipboard()` on `55a87fe` | Existing error path, unchanged. No timing or user impact measured. |

The draft keeps a timestamped record. Option A in the initial decision, deleting the metadata, was rejected in the first plan review. See `PLAN.md` for the revised decision and `FACTS.md` for the test limits.
