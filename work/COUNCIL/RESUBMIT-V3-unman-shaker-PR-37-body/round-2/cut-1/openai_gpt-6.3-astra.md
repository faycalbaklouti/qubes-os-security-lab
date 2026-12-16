REPLACE "Applying `qubes-doc.install` or `qubes-builder.install` fails at `pkg.installed`. dnf refuses to install `gh`:" WITH "`qubes-doc.install` and `qubes-builder.install` fail. At `pkg.installed`, dnf rejects `gh`:" because this keeps both state names and the failure point with fewer words.
REPLACE "Current `gh` packages are signed with GitHub's newer key 5612B36462313325." WITH "GitHub signs current `gh` packages with key 5612B36462313325." because the active voice is shorter and the table identifies the new key.
DELETE "Keyring checksum and fingerprints:" because the table labels already identify all three values.
REPLACE "Old key, expired 2026-09-05" WITH "Old key" because the preceding paragraph gives the expiry date.
REPLACE "New key, created 2026-04-07, signs current packages" WITH "New key, created 2026-04-07" because the preceding paragraph already says which key signs current packages.
REPLACE "In Fedora 42, 43 and 44 containers, the formula's two steps (`rpm --import` of `gh.asc`, then `dnf install gh`) fail on `main` and work on this branch, also without `rpm --import`." WITH "In Fedora 42, 43 and 44 containers, installing `gh` fails on `main` and works on this branch with or without importing `gh.asc` first." because the decisive lines give the exact commands.
REPLACE "The formula's two steps in a Fedora 44 qube (output shortened):" WITH "Fedora 44 qube (output shortened):" because the commands show both steps.
DELETE "The state, " because the following command names the state.
