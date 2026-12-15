1. The smallest change that fixes the symptom is to stop the install from importing every file in `/etc/pki/rpm-gpg` and import only the keys that dom0 update repositories use. That means dropping the `rpm --import /etc/pki/rpm-gpg/*` post-script and listing the needed keys in the Qubes profile, which Anaconda already imports from. The diff does only that.

   It has three parts. It deletes `50-qubes.ks` and its two spec references. It adds one line, `qubes-$releasever-unstable`, to `qubesos.conf`. It changes the literal `4.3` in `qubesos.conf:40` to `$releasever`. The `$releasever` change is needed on `main`: once the glob is gone, a literal `4.3` would leave devel installs without the devel host key their repositories are signed with (all 18 sampled devel packages carry key `1cbe626c`). On `release4.3` the change makes no difference, because `VERSION_ID=4.3` there.

2. The state belongs to `ImportRPMKeysTask.run()` (`pyanaconda/modules/payloads/payload/dnf/installation.py:361-407`). It reads `conf.payload.default_rpm_gpg_keys` (`pyanaconda/core/configuration/payload.py:142-144`), and the DNF payload schedules it in `post_install_with_tasks` (`dnf.py:470-473`). Places in the diff that compute, filter or schedule key imports:
   - `qubesos.conf:38-41`: the single list after the patch, with 1 line changed and 1 line added.
   - `50-qubes.ks:1-5`: the second importer, deleted.
   - `anaconda.spec.in:25` (`Source8:`) and `anaconda.spec.in:437` (`%{SOURCE8}` in `cp`): the scheduling of the deleted script, both removed.

   After the patch the repository has one importer and one list. A third importer exists outside this repository: qubes-release's `%posttrans` imports the same three keys by name. The diff doesn't touch it, and it agrees with the new list (the install journal in TESTS-SO-FAR.md shows the same three names). `0001-profile-add-Qubes-OS.patch:48-50` and the profile hunk of 0028 keep a stale copy of the list in `data/profile.d/qubesos.conf`. That copy is dead, because the spec installs `Source1` over it, so leaving it alone is correct (repository guide section 8).

3. The patch reuses three existing pieces: `ImportRPMKeysTask`, its `$releasever` and `$basearch` substitution (documented in `data/anaconda.conf:129-132`), and the profile option `default_rpm_gpg_keys`. It adds no helper of its own.

   What I searched:
   - `git grep` on `main` 388f85b for `50-qubes`, `Source8`, `SOURCE8`, `rpm-gpg` and `rpm --import`.
   - `git grep -i gpg` and `post-scripts` across all 47 `*.patch` files (only 0001, 0027 and 0028 matched; none of them imports keys at runtime).
   - The patched anaconda tree for `default_rpm_gpg_keys`, `ImportRPMKeysTask` and `post-scripts`.
   - `.qubesbuilder` and `Makefile`, to see whether any other source list names `50-qubes.ks`. None does.

   The repository has no unit-test fixtures (CI only runs `qb ... package build`), so there is no test to extend.

4. I would delete nothing.
   - Each of the 11 changed lines is needed. Without the `Source8:` removal, rpmbuild fails on the missing file. The `cp` change goes with it. The unstable line keeps a key that fresh installs have today. `qubes-dom0-unstable` names it, and marmarek's own qubes-release b2387d6 imports it by name, so dropping it would change behaviour.
   - Leaving `Source9` with its number and the gap at 8 follows 9dc9cf4, which left `Source7` unnumbered when a post-script was deleted. 4978dc6 reused that number later.
   - The diff adds no tests, so no test exercises a guard instead of a behaviour. The container arms and the three ISO installs sit outside the tree and observe behaviour: the key set and `rpmcanon`'s accept/refuse.

5. Changes beyond the bug, none of which I would remove:
   - Devel installs on `main` now import `qubes-devel-primary` instead of `qubes-4.3-primary`. This follows from the fix, and it matches the devel `qubes-dom0.repo`.
   - Devel installs log one `Failed to import the GPG key.` and continue, because qubes-release ships no `RPM-GPG-KEY-qubes-devel-unstable`. The commit message says so.
   - Any key file that an OEM or user kickstart's own `%post` drops into `/etc/pki/rpm-gpg` is no longer imported automatically. This is the glob behaviour the issue is about, but the message doesn't name it.
   - No operators, defaults of other options, version, rel or changelog change, and no existing tests change.

BLOCKING: none

NON-BLOCKING:
- The message doesn't say that key files added by a custom kickstart's `%post` are no longer imported. This is a visible change for OEM kickstart users, and it is the intended one. | Leave the code as it is. The prose step can decide whether one clause belongs in the PR body. Nothing needs removing from the commit.
- Commit message length. The repository's median body is 2 non-empty lines; this one has two paragraphs (about 190 words), though every sentence carries a fact a reviewer needs (why the glob is the bug, why unstable stays, why templates-community goes, the `$releasever` effect, the devel log line). | Optional cut: drop "Anaconda already imports the keys that the Qubes OS profile lists." and start the paragraph with "Extend the list of keys that the Qubes OS profile imports to the three keys ...".

CHOICE: n/a

VERDICT: ship
