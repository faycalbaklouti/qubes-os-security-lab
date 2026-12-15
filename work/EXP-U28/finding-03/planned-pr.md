TITLE: backup: mention template upgrades when migrating to a newer release [<kind>:<priority> set by the priority judge]

The migration section says to back up, install Qubes on the new machine, restore, and that "All of your settings and data will be preserved!". When the new machine runs a newer release, templates and standalones restored from the backup keep the old release's repositories. They stop getting updates when that release reaches end of life, and nothing warns about it (#8701).

The upgrade guide for 4.3 already has the step that fixes this (`qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade`, added after marmarek's comment on #8701), but users moving to new hardware read this section, not the upgrade guide. This adds one note that points there.

This is a documentation pointer only. Restoring an older-release template was not re-tested here; the behaviour is the one marmarek described on #8701.

Related to QubesOS/qubes-issues#8701

Written with AI assistance.
