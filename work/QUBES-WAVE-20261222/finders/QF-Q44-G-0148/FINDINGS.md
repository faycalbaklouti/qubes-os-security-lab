# Findings for Chunk Q44-G-0148

## LEAD Q44-G-0148-01 | qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:140 | Unsanitized mirror URLs and `pkg.location` allow newline/scheme/option injection into `curl` in DNF4 UpdateVMs (and `--urlprotocols` crashes with `NameError`)

- **Trust boundary:** `NetVM / untrusted repository or mirror -> UpdateVM (sys-whonix / Debian UpdateVM running DNF4)` (also `compromised upstream NetVM -> downstream UpdateVM` when an HTTP `baseurl`/`mirrorlist` or third-party template repository is queried).
- **Exact call chain:**
  1. `dom0` runs `qvm-template install/download` -> `qubesadmin/tools/qvm_template.py:728` invokes `qubes.TemplateDownload` in the configured UpdateVM.
  2. UpdateVM executes `qubes-core-agent-linux/qubes-rpc/qubes.TemplateDownload:3` -> `/usr/lib/qubes/qvm-template-repo-query download`.
  3. On DNF4-based UpdateVMs (including Debian 12, Debian 13, and Whonix Gateway 18, which ship `dnf` 4.x rather than `dnf5`), `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:106-108` invokes the vendored plugin:
     ```bash
     OPTS+=("--setopt=pluginpath=/usr/lib/qubes/dnf-plugins")
     urls="$($DNF downloadurl "${OPTS[@]}" --url --all-mirrors "$SPEC" | shuf)"
     readarray -t urls <<<"$urls"
     ```
  4. `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:106-159` (`DownloadCommand.run`) iterates over `pkg.repo._repo.getMirrors()` and prints `os.path.join(mirror, pkg.location.lstrip('/'))` to stdout, one entry per line.
  5. `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:111-115` loops over each newline-separated element `"$url"` and passes it directly to `curl` without `--` and without `--proto`:
     ```bash
     for url in "${urls[@]}"; do
         while true; do
             if curl --fail --silent --continue-at "$downloaded" -L "$url" -o - |\
                     dd bs=1M 2>"$status_file"; then
     ```

- **Attacker-controlled inputs, verbatim vulnerable code, and failure mode:**
  - The attacker controls repository metadata (`primary.xml` `<location href="..."/>`, which populates `pkg.location`) and/or mirror URLs (`mirrorlist` or `metalink` `<url>` entries, which populate `pkg.repo._repo.getMirrors()`).
  - Vulnerable code in `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:20-35` (missing `urllib.parse` import) and `140-158`:
    ```python
                    if self.opts.all_mirrors:
                        schemas = self.opts.urlprotocols
                        # pylint: disable=protected-access
                        mirrors = pkg.repo._repo.getMirrors()
                        for mirror in mirrors:
                            if schemas:
                                if urllib.parse.urlparse(mirror)[0] not in schemas:
                                    continue
                            print(os.path.join(mirror, pkg.location.lstrip('/')))
                    # either not self.opts.all_mirrors, or no metalink was set
                    if not mirrors:
                        url = pkg.remote_location(schemes=self.opts.urlprotocols)
                        if url:
                            print(url)
    ```
  - What goes wrong:
    1. **Newline injection splits one package URL into arbitrary `urls[]` entries:** `pkg.location` (from XML `<location href="..."/>`, where `&#10;` decodes to a literal LF `\n`) and `mirror` are never checked for `\n`, `\r`, or whitespace before `print(os.path.join(mirror, pkg.location.lstrip('/')))` at line 148. A single crafted `<location href="pkg.rpm&#10;file:///etc/passwd&#10;-K/path"/>` causes `DownloadCommand.run` to emit multiple lines to stdout, where lines 2+ begin at column 0 with arbitrary attacker-chosen text.
    2. **Unrestricted protocol schemes reach `curl` (SSRF and local file read inside UpdateVM):** `qvm-template-repo-query:107` does not pass `--urlprotocols`, and `DownloadCommand.run` does not enforce an `http`/`https` allow-list by default. Any injected or mirror-supplied `file://`, `gopher://`, `dict://`, `ftp://`, `tftp://`, or `http://127.0.0.1:<port>/...` URL is passed to `curl` inside the UpdateVM (which, on `sys-whonix` and `sys-firewall`, has loopback listeners such as `127.0.0.1:8082` tinyproxy and `127.0.0.1:9050` Tor SOCKS, and readable user/system files; `file://` output is streamed straight to `qrexec` stdout, though dom0's `rpmcanon` rejects non-RPM data while exposing byte counts/errors).
    3. **`curl` CLI option injection via leading `-`:** Because `qvm-template-repo-query:114` invokes `curl ... -L "$url" -o -` without `--`, any line starting with `-` emitted by `DownloadCommand.run` (via newline injection in `pkg.location` or a crafted `mirrorlist` entry) is interpreted by `curl` as a CLI option (for example `-K<file>` / `--config=<file>`).
    4. **Broken `--urlprotocols` filter (`NameError`):** Even if a caller passes `--urlprotocols=https` (or `http`) to restrict schemes in `DownloadCommand.run`, line 146 executes `urllib.parse.urlparse(mirror)[0]` without importing `urllib.parse`, crashing with `NameError: name 'urllib' is not defined` (the same missing import also appears in the dead nested helper `schemes_filter` at lines 124-132).

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - **UpdateVM uses DNF4:** True by default when the UpdateVM is `sys-whonix` (Whonix Gateway 18 ships `dnf 4.23.0-1`, not `dnf5`) or a Debian 12/13-based UpdateVM (`dnf 4.14.0`/`4.23.0`). Fedora 41+ UpdateVMs use `dnf5` and take a separate branch in `qvm-template-repo-query:91-100`.
  - **Attacker control of `primary.xml` (`pkg.location`) or `getMirrors()`:**
    - For the default `qubes-templates-itl` repository, `/etc/qubes/repo-templates/qubes-templates.repo` uses `metalink = https://yum.qubes-os.org/r$releasever/templates-itl/repodata/repomd.xml.metalink` (HTTPS), which cryptographically pins the SHA-256/SHA-512 hash of `repomd.xml` (and transitively `primary.xml`). Thus an upstream NetVM (`sys-net`) MITM alone **cannot** modify `primary.xml` or `metalink` for stock `qubes-templates-itl` over HTTPS.
    - This vulnerability is triggered when: (a) a user queries/installs from a community or third-party template repository using an untrusted/compromised repo server, HTTP `baseurl`, or HTTP `mirrorlist` (where `sys-net` or any network MITM controls `mirrorlist`/`repomd.xml`/`primary.xml`; note Qubes template repos do not set `repo_gpgcheck=1`), (b) `yum.qubes-os.org` or a mirrorlist source returns a non-HTTP/HTTPS mirror entry (`rsync://`, `ftp://`, etc.), or (c) an attacker compromises a configured third-party template repository and expects RPM GPG verification in dom0 (`rpmcanon`/`verify_rpm`) to prevent side effects in the UpdateVM.
    - **Unverified runtime detail:** Whether Debian's `librepo` / `libdnf2 0.74.0` XML parser strips or preserves `&#10;` inside `<location href="..."/>` when building the hawkey sack (`pkg.location`), and whether `librepo`'s `lr_metalink_parse_file` / `mirrorlist` parser allows `file://`/`gopher://` or leading-dash strings in `getMirrors()`, has not been tested live in this source-only audit.

- **Decisive observation for a verification test (description only):**
  1. Construct a minimal DNF4 test repository whose `primary.xml` sets `<location href="test-template-1.0.rpm&#10;file:///etc/hostname&#10;-V"/>` (and a second test with a `mirrorlist` containing `file:///etc/hostname` and `-V`), run `dnf downloadurl --setopt=pluginpath=/usr/lib/qubes/dnf-plugins --setopt=reposdir=<dir> --url --all-mirrors <pkg>` and observe whether multiple lines (including `file:///etc/hostname` and `-V`) are emitted to stdout and accepted by `qvm-template-repo-query`'s `curl` loop.
  2. Run `dnf downloadurl --setopt=pluginpath=/usr/lib/qubes/dnf-plugins --url --all-mirrors --urlprotocols=https <pkg>` against a metalink/mirrorlist repo and observe `NameError: name 'urllib' is not defined` at `dnf-plugin-downloadurl.py:146`.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ALL-LEADS.tsv`, and `/srv/lanes/qubeswave/ref/tracker/`.
  - Not previously reported or fixed. Earlier tracker findings on `qvm-template-repo-query` (`tracker/audit/phase1/core-agent.md` F10) covered only key-extraction path confinement, `/tmp` hashfile predictability, and DNF5 `urls=( $(shuf ...) )` glob expansion—none covered `dnf-plugin-downloadurl.py:140-148`, newline/scheme/option injection into `curl`, or the missing `urllib.parse` import.

- **Comparison with `r43` tree:**
  - `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py` in `r43` is **byte-for-byte identical** to `r44` (`diff -u` returned empty). Both `r43` and `r44` have the exact same code.

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar -k 10 r44:qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:DownloadCommand.run` and `qubesidx.py query --tree r44 -k 10 "mirror url curl download package remote location without scheme validation or option terminator"`.
  - Checked hits:
    - `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query` (`<script-main>`, lines 3-132; outside this chunk): **sibling/co-factor** — DNF5 path (`lines 91-100`) also passes `$DNF download --url --allmirrors` output into `curl ... -L "$url" -o -` without `--`, without `--proto =http,https`, and with unquoted `urls=( $(shuf -e "${urls[@]}") )` word-splitting (glob-expansion already noted in tracker F10, but missing `--` and `--proto` on `curl` at line 114 apply to both DNF4 and DNF5 paths).
    - `qubes-core-agent-linux/qubes-rpc/qubes.OpenURL` (`<script-main>`, lines 3-15): **clean** — explicitly allow-lists `http://* | https://* | ftp://*` via `case` before calling `qubes-open "$url"`.
    - `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py` (`_do_downloads`, `_get_query`, etc.): all remaining methods inspected in this chunk; no other URL-printing sink exists.

- **Confidence:** `medium` — the missing `urllib.parse` import (`NameError` on `--urlprotocols`), lack of URL scheme allow-listing, lack of newline/leading-dash sanitization in `DownloadCommand.run:144-148`, and missing `--`/`--proto` in caller `qvm-template-repo-query:114` are verified directly in source (and curl option/file:// execution was confirmed locally), **but** (1) exploiting it against default `qubes-templates-itl` is blocked by HTTPS metalink hash pinning unless a user uses an HTTP/third-party repo or compromised mirrorlist/repo server, and (2) `librepo`/`libdnf2`'s exact handling of `&#10;` in `<location href>` and non-HTTP schemes in `getMirrors()` requires a live DNF4 verification test.
