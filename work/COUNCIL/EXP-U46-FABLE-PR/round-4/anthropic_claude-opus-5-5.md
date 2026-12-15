1. **Smallest fix and scope.** The smallest fix is to stop `unzip` from restoring untrusted symlinks before the "repo" content is moved into the published build, and to publish only the same-directory file links that `repo-add` makes. The diff does only that. It also merges the two copies of the block into one helper (`api/gitlab_api.py:301-342`), so the fix exists once instead of twice. Option D (refuse only a linked `repo`) is smaller, but `after-fix.log` shows nginx serving the other links, so it fixes only half of the report.

2. **Owner of the state.** `unpack_repo_artifact()` (`api/gitlab_api.py:301-342`) owns it. It is called only at `api/gitlab_api.py:382` (`run_test`) and `api/gitlab_api.py:597` (`run_test_pr`). Nothing else in the diff downloads, unpacks, filters links or renames into `TARGET_REPO_DIR`. The base had the same block twice (main `:337-349` and `:564-576`); the head has it once. The `repo_url = ... + '/artifacts/raw/repo'` lines at `:381` and `:596` point at the same artifact, but they are older than this patch, the patch doesn't touch them, and the helper doesn't recompute them.

3. **Existing code that already does part of this.** I searched the patched file for `iter_content|artifacts|unzip|extract|symlink|os.rename|def run_test`. I also read the repository guide's "Reuse" row: its helpers are all Perl openQA helpers, and none applies to `api/`. The only other download, `run_test_iso()` (`:648`, comment at `:665`), unpacks nothing. The helper reuses `TARGET_REPO_DIR` (`:30`), the streamed `requests.get` loop, and `tempfile` as they were. Nothing else in the repository unpacks archives. The repository has no tests or fixtures (guide section 3, marmarek on PR #36).

4. **What I would delete.** Nothing that carries a row. I traced each of the five conditions at `:330-334` to the rows that need it:
   - `startswith('repo/')` is needed for the `../../evil`, `/abs/evil` and top-level `repo` rows. Without it, `normpath` accepts `../../evil` and `os.symlink` writes outside `tmp_dir`.
   - `normpath` is needed for `repo/../x` and for any `repo/../../x` escape.
   - `'/' in target` is needed for the absolute, relative and `../key.pub` targets.
   - `isfile` is needed for directory, missing, `.`, `..` and loop targets.
   - `islink` is the one condition that guards rather than changes behaviour. It decides only the "link chain, target first" row, where `a -> b -> key.pub` stays in one directory and ends at a regular file. The harness's own `links_leaving` check doesn't flag that chain under main either. It costs one line and makes the refusal the same whatever the order, because the link-first chain is already refused by `isfile`. I'd keep it (see NON-BLOCKING).

   The two passes are needed because `isfile(target)` must see the extracted files. `read(4096)` bounds memory for the 64 MiB row. The trailing slash in `'repo/'` covers the "repo is a regular file" and "repo -> file" rows.

5. **Changes beyond the bug.**
   - Modes come from the service umask instead of the stored modes. A stored 0755 file loses its execute bit, and stored mtimes are lost too. The real archives show 0 differences at umask 0022.
   - The empty `<buildid>/repo` directory is no longer published.
   - An already existing empty `<buildid>` is now replaced. Main raised `FileExistsError` there.
   - Names like `../x` and `C:/x` outside `repo/` no longer make the whole request fail as `unzip` did. They are sanitised and not published.
   - A refused archive gives HTTP 500 with the entry in the log, like every other failure after the parameter checks.
   - No operator, default, endpoint or test changes. `subprocess` is still used (`:427`, `:633`, `:689`). pyflakes shows only the existing `job_details` warning, before and after.

BLOCKING: none

NON-BLOCKING:
- `api/gitlab_api.py:334` `or os.path.islink(target)` is the only condition with no security effect: it refuses chains of links that were already checked. | Keep it, because it makes the refusal the same whatever the order and keeps the allow-list at the exact `repo-add` shape. If the PR text lists what is refused, say chains are refused on purpose and are not a leak.
- The umask, mtime, empty-`repo/` and empty-existing-build differences are public behaviour, and `after-fix.log` and the function check show them. | Name the umask and 0755 change in one line of the PR text, as the commit body already does. No code change.
- `api/gitlab_api.py:304` docstring line "The artifact may come from a PR, so its content is not trusted." says the same as the `untrusted_` names. | It can stay; drop it only if the maintainer asks for a shorter function.

CHOICE: n/a

VERDICT: ship
