# Update pihole to v6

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

Update pihole to v6

## What does this PR change

Does not install lighttpd anymore as everything is handled by pihole-FTL.

Configure the `pihole.toml` via the API instead of providing a file as the configuration is much larger, not easily editable with regex replace and using API is the correct way to programmatically do this.

---

Wait till upstream stops patching v6  so frequently as they keep finding critical errors on the migration mechanism.
