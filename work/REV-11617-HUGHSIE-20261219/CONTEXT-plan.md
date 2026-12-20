# Context for the plan critique (verbatim sources)

## The maintainer comment being answered

hughsie, https://github.com/fwupd/fwupd/pull/11617#issuecomment-7869597400 (2026-12-19T15:23:37Z):

> I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`

PR fwupd/fwupd#11617 "qubes: Require a PKCS#7 signature on downloaded metadata [sec:low]": adds an openssl `cms -verify` of the exported .p7b in dom0 (`handle_metadata_update()`), on top of the existing `jcat-tool verify`, because `jcat-tool verify` exits 0 for a jcat file that lists only a checksum, and `update-heads` stages the firmware image named by that metadata in /boot/updates. +64/-1 in contrib/qubes/src/fwupd_receive_updates.py, +1 in contrib/fwupd.spec.in, +116 test lines.

## Earlier maintainer thread (fwupd/fwupd#8821)

hughsie, 2026-03-02: "I think we should close thing now, since we dropped GPG support in 575b0f08281799962e8fbf6ac2ff570066fa3fe7 recently. I think I've updated all the qubes stuff to use JCat instead."

marmarek, 2026-03-02: "While dropping GPG support is totally understandable, I'm not very happy about JCat either... The qubes wrapper verifies its selected parts separately for a reason (for example to avoid issues like https://github.com/advisories/GHSA-phhj-vpf5-5666). Plus PKCS#7 also isn't exactly easy to get right. How test coverage of jcat-tool looks like?"

hughsie, 2026-03-02: "https://github.com/hughsie/libjcat/blob/main/libjcat/jcat-self-test.c -- but I don't think the solution to "we don't trust your crypto" should be "we're doing to do our own crypto instead"."

marmarek, 2026-03-02: "It isn't really "instead", it's more "add extra pre-verification _too_". So, you'd need two, similar bugs to bypass it."

## Code on fwupd main (1a54fb07, unchanged in these files at 2db4da677, 2026-12-20)

src/fu-engine.c, fu_engine_update_metadata() (what `fwupdmgr refresh FILE SIG REMOTE` reaches over D-Bus):

```c
	FuJcatVerifyFlags jcat_flags =
	    FU_JCAT_VERIFY_FLAG_REQUIRE_CHECKSUM | FU_JCAT_VERIFY_FLAG_REQUIRE_SIGNATURE;
	...
	jcat_item = fwupd_jcat_file_get_item_default(jcat_file, error);
	...
	results = fu_jcat_context_verify_item(self->jcat_context, bytes_raw, jcat_item, jcat_flags, error);
	...
	/* verify the metadata was signed later than the existing
	 * metadata for this remote to mitigate a rollback attack */
	jcat_result_old = fu_engine_get_system_jcat_result(self, remote, &error_local);
	... fu_engine_validate_result_timestamp() -> NOTHING_TO_DO "signing timestamp was not newer",
	    INVALID_FILE "new signing timestamp was %d seconds older"
```

src/fu-jcat-context.c, fu_jcat_context_verify_item(): all checksum blobs must verify; "we only have to have one non-checksum method to verify"; with REQUIRE_SIGNATURE and no verified signature: "signatures were required, but none verified".

src/fu-engine-cli.c, `fwupdtool jcat-verify FILENAME [SOURCE]`: verifies each blob with fu_jcat_context_verify_blob() and prints PASSED/FAILED/SKIPPED per blob; it fails only if a blob fails, so a jcat holding only checksums passes.

contrib/qubes/src/qubes_fwupdmgr.py:
- refresh_metadata(): `_download_metadata()` (UpdateVM download, dom0 copy, `jcat-tool verify`), then `fwupdmgr refresh self.metadata_file self.metadata_file_jcat remote_name`; remote_name is "lvfs-testing" if "testing" is in the URL, else "lvfs".
- heads_update(): `_download_metadata()` with METADATA_URL = "https://fwupd.org/downloads/firmware.xml.xz", then `self._parse_metadata(self.metadata_file)` (xzcat/zcat, ElementTree), then downloads and stages the Heads ROM. It never calls fwupdmgr refresh.
- main(): unknown flags are ignored (each flag is matched with `==` or `in`).

contrib/qubes/src/fwupd_receive_updates.py: `_jcat_verification_without_postquantum()` (18 lines) and `_jcat_verification()` (36 lines) exist only for `jcat-tool verify`; `--ignore-postquantum` is threaded through 20 lines in the two files.

contrib/fwupd.spec.in: qubes-dom0 and qubes-vm `Requires: libjcat >= 0.1.6`; the main package no longer needs libjcat (libjcat merged into fwupd in ce55a6b61, 2026-05-15). The VM side still runs `jcat-tool info` and `jcat-tool export`.

## Live LVFS data (downloaded 2026-12-20 ~20:40 UTC, generation 09287)

- https://fwupd.org/downloads/firmware.xml.xz.jcat: item firmware-09287-stable.xml.xz, PKCS#7 signingTime Dec 18 21:41:39 2026 GMT (LVFS CA and LVFS CA 2025PQ blobs).
- https://cdn.fwupd.org/downloads/firmware.xml.zst.jcat: item firmware-09287-stable.xml.zst, signingTime Dec 18 21:43:33 2026 GMT.
- lvfs remote: MetadataURI=https://cdn.fwupd.org/downloads/firmware.xml.@compression@, where meson picks zst when available (Fedora/Qubes dom0 uses .zst).
- firmware.xml.xz has 4,553 components and firmware-testing.xml.xz 960; no component id contains "heads." (only SteelSeries "Headset" ids contain "heads").

## Authors of the Qubes code involved

- contrib/qubes/src/qubes_fwupd_heads.py: first written by Norbert Kamiński <email>; later commits by Richard Hughes, Peter Hutterer, Marek Marczykowski-Górecki.
- `--ignore-postquantum`: f635440d9, Filip Gołaś <email>, 2026-05-27.
- dom0 `jcat-tool verify` on the downloaded jcat: 575b0f082, Richard Hughes, 2026-02-26 (replaced the PGP/sqv check).


## The newer maintainer review being answered (fwupd/fwupd#11617)

hughsie, review 6432442659 CHANGES_REQUESTED, 2026-12-20T20:52:35Z, with inline comment 4994960056 on contrib/qubes/src/fwupd_receive_updates.py line 116 (the `openssl cms -verify` command the PR adds):

> yet another external tool seems kinda crazy

## heads_update() on main (contrib/qubes/src/qubes_fwupdmgr.py)

```python
    def heads_update(
        self, device=None, whonix=False, metadata_url=None, ignore_postquantum=False
    ):
        """
        Updates heads firmware

        Keyword arguments:
        device -- Model of the updated device
        whonix -- Flag enforces downloading the metadata updates via Tor
        metadata_url -- Use custom metadata from the url
        """
        if not metadata_url:
            metadata_url = METADATA_URL
        metadata_name = os.path.basename(metadata_url)
        self.metadata_file = os.path.join(FWUPD_DOM0_METADATA_DIR, metadata_name)
        self._get_hwids()
        if device is None:
            device = self._get_hwid_device()
        self._download_metadata(
            whonix=whonix,
            metadata_url=metadata_url,
            ignore_postquantum=ignore_postquantum,
        )
        self._parse_metadata(self.metadata_file)
        if self._gather_firmware_version() == EXIT_CODES["NOTHING_TO_DO"]:
            return EXIT_CODES["NOTHING_TO_DO"]
        if self._parse_heads_updates(device) == EXIT_CODES["NOTHING_TO_DO"]:
            return EXIT_CODES["NOTHING_TO_DO"]
        self._download_firmware_updates(
            self.heads_update_url, self.heads_update_sha, whonix=whonix
        )
        return_code = self._copy_heads_firmware(self.arch_path)
        if return_code == EXIT_CODES["NOTHING_TO_DO"]:
            sys.exit(EXIT_CODES["NOTHING_TO_DO"])
        elif return_code == EXIT_CODES["SUCCESS"]:
```

README: `# qubes-fwupdmgr update-heads --device=x230 --url=<custom-metadata-url>`. doc/heads_update.md: "ThinkPad x230 is now the only laptop that has Heads ROM in the custom LVFS storage." The tests use CUSTOM_METADATA = "https://fwupd.org/downloads/firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz".

That file (Last-Modified 8 Dec 2026, 17 components) holds `com.3mdeb.heads.x230.firmware` with releases 0.2.4 (2020-09-09), 0.2.3 and 0.2.2 (2020-09-07); public stable and testing metadata hold no Heads component. `fedd851ef` (Marek Marczykowski-Górecki, 2023-02-24): "qubes: Mark 'update-heads' as experimental".

## Live check: fwupd's own metadata check with update-heads' files (fwupd 2.1.10, Fedora 45 container, lab host)

Script: rollback-check.sh. `fwupdtool refresh FILE JCAT REMOTE` reaches fu_engine_update_metadata(), the same function as `fwupdmgr refresh` over D-Bus.

```
uname: 7.0.0-1021-aws  host boot_id: 01ef7bf1-d7c3-428f-b267-d98f2b13ad88
Sun Dec 20 21:15:59 UTC 2026
dnf exit=0
fwupd-2.1.10-1.fc45.x86_64
total 3800
-rw-r--r-- 1 root root   10210 Dec 20 21:16 firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz
-rw-r--r-- 1 root root   15076 Dec 20 21:16 firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz.jcat
-rw-r--r-- 1 root root 1810064 Dec 20 21:16 firmware.xml.xz
-rw-r--r-- 1 root root   15057 Dec 20 21:16 firmware.xml.xz.jcat
-rw-r--r-- 1 root root 2017756 Dec 20 21:16 firmware.xml.zst
-rw-r--r-- 1 root root   15047 Dec 20 21:16 firmware.xml.zst.jcat

== A: lvfs holds the stable feed (what qubes-fwupdmgr refresh stores)

$ fwupdtool refresh firmware.xml.zst firmware.xml.zst.jcat lvfs
exit=0
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst 2017756 bytes
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst.jcat 15047 bytes

$ fwupdtool refresh firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz.jcat lvfs
new signing timestamp was 920228 seconds older
exit=1
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst 2017756 bytes
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst.jcat 15047 bytes

$ fwupdtool refresh firmware.xml.xz firmware.xml.xz.jcat lvfs
new signing timestamp was 114 seconds older
exit=1
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst 2017756 bytes
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst.jcat 15047 bytes

$ fwupdtool refresh firmware.xml.zst firmware.xml.zst.jcat lvfs
signing timestamp was not newer
exit=2
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst 2017756 bytes
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst.jcat 15047 bytes

== B: lvfs empty, then the 3mdeb Heads metadata

$ fwupdtool refresh firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz firmware-3c81bfdc9db5c8a42c09d38091944bc1a05b27b0.xml.gz.jcat lvfs
exit=0
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst 10210 bytes
  stored: /var/lib/fwupd/metadata/lvfs/firmware.xml.zst.jcat 15076 bytes
17
podman exit=0
```
