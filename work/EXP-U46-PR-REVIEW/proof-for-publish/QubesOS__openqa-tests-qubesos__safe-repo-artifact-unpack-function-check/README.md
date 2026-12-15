# Function-level check of the repo artifact unpacking

`unpack_check.py` runs two implementations on the same archives and compares what each one publishes and whether anything outside the target directory changes:

- the code on main (75ca7bdb): `unzip` into the build directory, then the loop that renames the entries out of `repo/`;
- `unpack_repo_artifact()`, loaded unchanged from the patched `api/gitlab_api.py`.

Only the artifact download is replaced, by a stub that returns the archive bytes. Python's `zipfile`, Info-ZIP UnZip and the filesystem are real. This check complements the run on a real openQA instance; it does not replace it.

```
python3 unpack_check.py <patched api/gitlab_api.py> qubes-core-qrexec.zip qubes-core-admin.zip
```

The two real archives are the `publish:repo` artifacts of GitLab jobs 18935130851 (qubes-core-qrexec, with the Arch `repo-add` links) and 18945262303 (qubes-core-admin). The other 30 archives are built by the script.

| Archives | main | fix |
|---|---|---|
| The two real archives | published | same files, modes and links, without the empty `repo/` folder |
| Symlinked `repo` folder, links leaving `repo/`, directory links, link chains, bad names, special files | outside directory emptied, or escaping links published | refused, nothing published, nothing outside changed |
| Corrupt, encrypted or clashing entries | error, with a partial build directory left behind | refused or error, nothing left behind |

`unpack-check-f6e79b1d.jsonl` and `unpack-check-trimmed.jsonl` have one line per archive for commit f6e79b1d and for the version with the dead checks removed. Their outcomes match in every case except the error type when the build directory already exists, which is an error in both.

Ran on Ubuntu 24.04 with Python 3.12.3 and UnZip 6.00 (Debian).
