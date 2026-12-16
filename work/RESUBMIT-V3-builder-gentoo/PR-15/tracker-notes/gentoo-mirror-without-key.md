# qubes-builder-gentoo: a binary mirror without a key is added unchecked

Tracker note, not submitted. The original QubesOS/qubes-builder-gentoo#15 refused such a mirror, and the rework of 16 Dec 2026 dropped that change.

## What it is

With `GENTOO_MIRROR` set to a URL, a plus sign and a key fingerprint, the build checks the signature of the mirror's package index once. Then it adds the mirror as a binary package host. The code is on lines 117-146 of `prepare-chroot-base` at `c668a71`. Without the key part, the mirror is added with no check at all. qubes-builderv2 passes `GENTOO_MIRROR` to the template scripts.

## Why it stays as it is

It is the maintainer's choice. fepitre added the case without a key on purpose in `b127cae`, "Allow GENTOO_MIRROR without signed 'Packages' file", on 16 Oct 2020. He fixed it two days later in `1527497`.

The comment above the block calls even the keyed check "a fragile method": it checks the index once, and nothing verifies the packages afterwards. A build that sets a mirror without a key trusts that mirror by its own configuration. Refusing it would break such builds, and builds that don't set a mirror gain nothing.

## The change that was dropped

```diff
@@ -127,6 +127,10 @@
         GENTOO_MIRROR="$(echo "${GENTOO_MIRROR}"+ | cut -d '+' -f1)"
+        if [ -z "${GENTOO_MIRROR_KEY}" ]; then
+            echo "Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key."
+            exit 1
+        fi
         if [ -n "${GENTOO_MIRROR_KEY}" ]; then
```

Written with AI assistance: an AI agent read the code and its history and wrote this note, and no step was checked by hand.
