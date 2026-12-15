# Context for REV-2071-DEEPLOW: freedomofpress/securedrop-workstation#2071

Our open PR, one commit 9f77268572f4 on base b7f8edbd553f (main has since moved by one unrelated file).
Title: "copy_pub_key_to_usb: check /media/ before shlex.quote [bug:low]". Fixes #2070 (a user-facing bug: a USB drive whose label has a space, such as "USB DISK", is refused by `securedrop-submission-key export --target usb` because the /media/ prefix check runs after shlex.quote() added a leading quote).
Non-security PR. The repository has no Signed-off-by / DCO convention; commit subjects are plain imperative sentences without a component prefix. CI: ruff (line length 100), mypy (disallow_untyped_defs), pytest tests/ (make test-local, outside dom0 with qubesadmin stubs), RPM build + reprotest.
Maintainers: legoktm, deeplow. deeplow's own draft PR #2025 ("Import the Submission Key's public key from USB") moves the sd-admin import into sd-admin so dom0 doesn't parse it; its body says "Tests are needed."

## Review 6357887766 by deeplow (CHANGES_REQUESTED, 2026-12-15T19:01:38Z, empty body), two inline comments on files/securedrop-submission-key.py line 225

Comment 4934868978 (18:45:20Z):
> Thanks for the suggestion. Because of UTF-8 is too wide in scope, at this time we may just simply opt for a documentation change requiring ascii-named drives. I have some draft code for doing this without doing this sort of parsing in dom0 (see https://github.com/freedomofpress/securedrop-workstation/pull/2025/).
> 
> (CC @nathandyer on the docs needs)
> 
> But you also bring a good point on `shlex.quote` regarding whitespaces and the `startswith` part. So I'd say we could keep that bit.

Comment 4935089453 (19:01:31Z, reply in the same thread):
> Another point that your prompt invokes is that we could probably fail on errors.
> 
> I was thinking of something like this:
> 
> ```python
>         try:
>             untrusted_directory = stdout.decode("ascii").removesuffix("\n")
>         except UnicodeDecodeError:
>             raise SubmissionKeyException("selected folder path is not ASCII")
> 
>         # Only printable ASCII, so it is safe to print
>         if any(not 0x20 <= ord(c) <= 0x7E for c in untrusted_directory):
>             raise SubmissionKeyException("selected folder path has control characters")
> ```

## Current PR diff (head 9f77268572f4)

```diff
diff --git a/files/securedrop-submission-key.py b/files/securedrop-submission-key.py
index 6237325..78a4c6f 100644
--- a/files/securedrop-submission-key.py
+++ b/files/securedrop-submission-key.py
@@ -218,9 +218,11 @@ def copy_pub_key_to_usb(vm: qubesadmin.vm.QubesVM, overwrite: bool) -> None:
             stdout, _ = vm.run_service_for_stdio("qubes.SelectDirectory")
         except subprocess.CalledProcessError:
             raise SubmissionKeyException("no folder selected")
-        untrusted_directory = stdout.decode("ascii", errors="ignore")
-        directory = shlex.quote(untrusted_directory.removesuffix("\n"))
-        if directory.startswith(("/media/", "/run/media/")):
+        untrusted_directory = stdout.decode("utf-8", errors="ignore").removesuffix("\n")
+        # check the path before quoting it, quoting adds a leading "'" when the
+        # path contains spaces (e.g. "/media/user/USB DISK")
+        directory = shlex.quote(untrusted_directory)
+        if untrusted_directory.startswith(("/media/", "/run/media/")):
             break
         print(f"Selected folder is not on a USB drive: {directory}")
         if input("Pick another folder? [Y/n] ").lower() == "n":
@@ -248,7 +250,7 @@ def copy_pub_key_to_usb(vm: qubesadmin.vm.QubesVM, overwrite: bool) -> None:
             stdout=subprocess.DEVNULL,
             stderr=subprocess.DEVNULL,
         )
-        print("Failed to unmount drive")
+        print("USB drive unmounted")
 
     except subprocess.CalledProcessError:
         print(f"{BOLD}{RED}WARNING:{RESET} failed to unmount drive", file=sys.stderr)
```

## copy_pub_key_to_usb() at the PR head

```python


def copy_pub_key_to_usb(vm: qubesadmin.vm.QubesVM, overwrite: bool) -> None:
    """
    Ask the user for a folder on the USB drive attached to 'vm', copy the
    public key there and lock the drive
    """
    while True:
        print(
            f"Opening '{vm.name}'... afterwards, please unlock the "
            "drive and choose a folder on it..."
        )
        try:
            stdout, _ = vm.run_service_for_stdio("qubes.SelectDirectory")
        except subprocess.CalledProcessError:
            raise SubmissionKeyException("no folder selected")
        untrusted_directory = stdout.decode("utf-8", errors="ignore").removesuffix("\n")
        # check the path before quoting it, quoting adds a leading "'" when the
        # path contains spaces (e.g. "/media/user/USB DISK")
        directory = shlex.quote(untrusted_directory)
        if untrusted_directory.startswith(("/media/", "/run/media/")):
            break
        print(f"Selected folder is not on a USB drive: {directory}")
        if input("Pick another folder? [Y/n] ").lower() == "n":
            raise SubmissionKeyException("export cancelled")

    target_path = f"{directory}/{Path(SD_ADMIN_PUB_KEY_FILE_NAME).name}"
    copy_file_to_qube(
        local_path=DOM0_PUB_KEY_PATH,
        target_qube=vm,
        target_path=target_path,
        overwrite=overwrite,
        sudo=True,
    )

    print("Public key successfully exported to USB device")
    try:
        # Unmount the filesystem (optional)
        subprocess.run(
            [
                "qvm-run",
                vm.name,
                f"udisksctl unmount -b $(findmnt -no SOURCE --target {directory})",
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        print("USB drive unmounted")

    except subprocess.CalledProcessError:
        print(f"{BOLD}{RED}WARNING:{RESET} failed to unmount drive", file=sys.stderr)
```

## tests/test_submission_key.py today

Tests only `generate` (3 tests) through a `run_main` fixture that loads the script with conftest's `load_non_standard_module`; nothing tests the USB export. deeplow wrote or reorganized these tests (a4d234f, 6aa2d8a, ed51c46, 6344a46).
