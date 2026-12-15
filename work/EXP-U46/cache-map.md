# EXP-U46 cache map: qubes-builderv2 `12fc331b832e`

Source reading of every cache read/write path. "Writer" is the cage or host code that produces the content; "Key" is what decides "unchanged, reuse it"; "Verified on read" says whether the consumer checks content or trusts the path.

| Cache (host path under `artifacts/`) | Writer | Key ("unchanged" decision) | Reader | Verified on read |
|---|---|---|---|---|
| `cache/chroot/<dist>/<nva>/` mock root_cache, `dnf_cache`, `root_cache_install/cache.tar.gz` (RPM) | `chroot_rpm` init-cache cage (mock `--init`, then `--install` of `cache.<dist>.packages`) | `<nva>.init-cache.yml`: package list + `install-packages` flag only (not mirrors, not package versions, not age) | `source_rpm` / `build_rpm` copy it into their cage, mock `--no-clean --plugin-option=root_cache:age_check=False` | No. Trusted by path. Packages were GPG-checked by dnf inside the init cage when installed. |
| `cache/chroot/<dist>/<nva>/pbuilder/base.tgz`, `aptcache/` (Debian/Ubuntu) | `chroot_deb` init-cache cage (`pbuilder create`, `apt-download-packages`) | same yml key | `build_deb` copy-in, `pbuilder update`/`build` | apt in the build cage verifies repository signatures for anything it installs from `aptcache`; base.tgz trusted by path |
| `cache/chroot/<dist>/<nva>/root.tar.gz` (Arch) | `chroot_archlinux` init-cache cage | same yml key | `build_archlinux` copy-in, untarred as root in cage | No (pacman keyring re-initialised, packages from the tarball trusted) |
| `cache/installer/chroot/mock/<nva>` | installer init-cache cage | none (recreated on every init-cache unless `--templates-only`) | installer prep/build | No |
| `cache/installer/templates/*.rpm` | installer init-cache cage (`dnf download`), merged on host by `update-templates-cache` (LocalExecutor) | file name only (existing name is kept) | installer prep (`qubes-host` repo, gpgcheck=0) → ISO | **No** on stock; this is advisory 63 / `qubes-builderv2#273` (not repeated here) |
| `cache/installer/Qubes-<iso>/` (work, rpm, installer.repo) | installer prep cage | ISO name | installer build | Host only checks file extensions are `.rpm` |
| `sources/<component>/` | fetch cage (git clone + tag verification inside the cage), copy-out | `source-hash` (sha512 over the tree minus `.git` and `.gitignore` matches) recorded in `fetch/source.fetch.yml` | every later stage (copy-in), host reads `.qubesbuilder`, `version`, `rel` | Tag verified inside the fetch cage only; copy-out isolation is `qubes-builderv2#274` (ours, open) |
| `distfiles/<component>/` | fetch cage (download), host `verify-file` (LocalExecutor) checks sha256/sha512/signature from `.qubesbuilder` before moving in | file exists → skip download | prep cages copy-in | Yes, on download; later trusted by path |
| `components/<c>/<ver>/<dist>/<stage>/*.yml` + artifacts | each stage's cage via copy-out | `source-hash` equality skips prep/build/list-deps | next stage, publish | Host validates names (`is_filename_valid`), signatures checked at sign/publish (`sign-rpm --check-only`) |
| `repository/<dist>/<component>_<version>/` | host `provision_local_repository` (hardlinks from build artifacts) | rebuilt on every build/sign | build cages of other components (`builder-local`, gpgcheck=0 / `[trusted=yes]`) | No (by design: unsigned local repo of this builder's own builds) |
| `templates/qubeized_images/<t>/root.img`, `templates/<t>.prep.yml` | template prep cage | prep timestamp + `root.img` exists → skip | template build cage | No |
| `components/<c>/noversion/devel` | host | counter file | version strings | digit-only check |

## What can cross between jobs

- A component's build/prep cage never writes a host cache: all executors copy files in (podman `cp`, qfile, scp), there is no bind mount of `artifacts/`. Checked in `executors/{container,qubes,local,windows}.py`.
- Shared, cross-component state is written only by: init-cache cages (dist-wide chroot caches, from `builder.yml` package lists, not from component content), the fetch cage of each component (`sources/<component>/`), and host code (`repository/`, hardlinks).
- `qb list-deps update` is the one path where component content (spec `BuildRequires`, debian/control, PKGBUILD `makedepends`) flows into a dist-wide cache key (`cache.<dist>.packages` in `builder.yml`). It is a manual maintainer command and the result is written into a config file the maintainer reviews. See finding-02.
- Windows: `windows` executor uses a fresh disposable per build. `windows-ssh` (opt-in) reuses one Windows machine and only clears `c:\builder`; anything a build changes elsewhere persists to the next component. That is the documented design of that executor ("doesn't use a dispvm").
