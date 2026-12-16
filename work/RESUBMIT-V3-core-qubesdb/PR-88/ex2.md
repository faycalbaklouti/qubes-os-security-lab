Title: client: improve resolving qubesdb-cmd command (QubesOS/qubes-core-qubesdb#73, marmarek, merged 2026-06-01)

Fix resolving command based on argv[0] also when the tool is called via
a full path with '-' somewhere in it. Look for the last '-', not the
first one.
