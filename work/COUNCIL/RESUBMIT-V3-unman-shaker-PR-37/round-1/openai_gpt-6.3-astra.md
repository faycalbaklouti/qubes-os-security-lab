BLOCKING: none

NON-BLOCKING:
- The smallest fix for the reported installation failure is to update both bundled `gh.asc` files. The diff also corrects DNF's fallback key source. | Keep both changes. The Fedora 42, 43 and 44 logs show `asc-only` succeeds, `main-noimport` fails and `pr-noimport` succeeds.
- `qubes-builder/install.sls:3-14` and `qubes-doc/install.sls:3-14` own key installation. The inputs are `qubes-builder/gh.asc:1-104`, `qubes-doc/gh.asc:1-104`, `qubes-builder/gh-cli.repo:6` and `qubes-doc/gh-cli.repo:6`. | Keep both copies. `qubes-builder.spec:19` and `qubes-doc.spec:23` package separate directories. The diff duplicates no computation, filtering or scheduling.
- I searched for `gh.asc`, `gh-cli`, `githubcli`, `cli.github.com`, both key IDs, `rpm --import`, `gpgkey` and test fixtures. | Reuse the existing Salt `file.managed` and `cmd.run` states as written. No shared key helper, constant or applicable test fixture exists.
- Both keyrings retain the expired certificate at lines 1-52. RPM still warns about it, but imports the new signing key and successfully installs `gh`. | Delete no hunks. Both copies match the recorded vendor SHA-256. There are no new branches, guard-only tests or changes to existing tests.
- DNF now fetches GitHub's archive keyring instead of requesting one key ID from Ubuntu's keyserver. | Keep this change for the demonstrated fallback failure. Signature checking, repository enablement, package selection and Salt execution order remain unchanged.

CHOICE: n/a

VERDICT: ship
