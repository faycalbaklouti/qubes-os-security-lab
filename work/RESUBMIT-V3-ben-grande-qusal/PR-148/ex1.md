# Bump Fedora version

Fix: https://github.com/ben-grande/qusal/issues/108
Fix: https://github.com/ben-grande/qusal/issues/57

## Contribution checklist

Before contributing, I, the opener of this request:

-   [x] Agree to use the same license of each modified file;
-   [x] Have followed the [contribution guidelines](docs/CONTRIBUTE.md);
-   [ ] Have tested it locally;
-   [x] Have committed locally and not through a git hosting service such as
    GitHub Web; and
-   [x] Have reviewed and updated any documentation if relevant.

Lacking to check any of the above can result in the rejection of the
contribution without no further comment.

## What does this PR aims to accomplish

Bump Fedora to 41.... just that... easy ain't it...

I am trying to avoid changing the `management_dispvm` on a per qube basis of Fedora based qubes... but for that to happen, the dependency ordering has to be enforced. For example, to even get to `tpl-qubes-builder`, it is a huge burden:

1. `fedora-xfce`: because a dvm of it will server for fedora-minimal
2. `fedora-minimal`: because `mgmt` and `qubes-builder` will be based from it
3. `mgmt`: because it is better to enforce having a fedora based mgmt qube
4. `qubes-builder`: now we are here...

## What does this PR change
<!-- Issues must be referenced if they exist
https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/using-keywords-in-issues-and-pull-requests
-->

- Increase Fedora version
- Remove python3-urllib workaround
- Depend on `fedora-xfce` (current upstream default template) instead of old default template `fedora`
- Update package names on newer Fedora (TODO)
