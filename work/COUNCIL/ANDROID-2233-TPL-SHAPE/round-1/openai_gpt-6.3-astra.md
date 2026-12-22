BLOCKING:
- `deps/patches/qubes-core-agent-linux_qubes-rpc_qubes.Filecopy:17` (0003) | Delete the Android-specific `exec`. The patched `qubes-rpc/qfile-unpacker.c:182–195` overrides the supplied UID with 1023, discards the supplied directory and reconstructs it from `QREXEC_REMOTE_DOMAIN`. Lines 129–165 already accept the optional flag without positional arguments. | Keep the directory ownership and mode fix. Both paths use the existing `exec` at line 19. Regenerate the nested patch metadata: its current postimage `5cfe2015` belongs to v4, not the reviewed wrapper (`29502555`).

NON-BLOCKING:
- Smallest fix | Keep Android’s registry and app data together on the private volume in app qubes and disposables, and install template apps there after boot. The series also repairs demonstrated build, startup and file-copy failures.
- State ownership | `qubes-fs-stage2.sh:21–46` selects the layout, `:48–52` verifies the mount, `:56–78` checks and marks the volume, and `:80–83` rejects unknown persistence. `qubes-post-boot.sh:7–19` repeats the persistence filter for a separate operation and owns the install record. `tests/qubes.dev.AndroidTests:150–156` reads persistence twice to validate the value and select the expected device.
- Scheduling | `init.rc:651–655,969`, `qubes-init.sh:32` and `qubes-init.rc:2,10–14` establish the startup order. The four daemon starts moved rather than being duplicated.
- Existing helpers | Searched the image scripts, init definitions, agent patches, pinned `init/functions` and test service. Keep `DATA_DIRS`, `SYSTEM_DATA_PATH`, `qubes.db.ready`, the existing boot-completed hook and `run()`. `is_rwonly_persistent:78–80` misses disposables; `is_fully_persistent:74–76` serves the test.
- Tests | Keep the four device comparisons: reverting the feature failed all four in both affected qube types. Line 150 checks a guard, not shutdown behavior, but prevents unknown values from passing as private layouts. Line 144 preserves the byte comparison without overwriting an existing file.
- Other behavior | `qubes-init.sh:8` enables unrestricted privcmd. Fully persistent qubes now leave regular files in place. Template updates can reinstall locally removed apps. The README uses `maxmem=8000`; the final timing measurements used `maxmem=0`. Keep that distinction explicit.
- Evidence | Reviewed tree `880b281ade8083deaef4265591d4edf346cc2000`. The supplied live results cover that image, not the proposed Filecopy cut. Recheck ordinary and allow-all-names transfers on the reduced tree.

CHOICE: n/a
VERDICT: shrink
