# Findings — Chunk Q44-G-0153

## LEAD Q44-G-0153-01 | qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:39 | Unconstrained file write via wrapper extraction and DNF option injection via `$SPEC`

- **Trust boundary & call chain:**
  - `non-dom0 RPC caller (delegated MgmtVM/GuiVM or custom qrexec policy) -> UpdateVM (sys-firewall / sys-whonix)`
  - Call chain: `qubes.TemplateSearch` (`qubes-core-agent-linux/qubes-rpc/qubes.TemplateSearch:3`) or `qubes.TemplateDownload` (`qubes-core-agent-linux/qubes-rpc/qubes.TemplateDownload:3`) -> `exec /usr/lib/qubes/qvm-template-repo-query {query|download}` -> option/spec parser (`qvm-template-repo-query:7-23`) -> wrapper file extractor (`qvm-template-repo-query:31-46`) -> `$DNF` invocation (`qvm-template-repo-query:79,81,93,99,107`).
- **Attacker control, vulnerable code, and defect:**
  - Any caller allowed to invoke `qubes.TemplateSearch` or `qubes.TemplateDownload` controls all of stdin (both the pre-`---` option/spec lines and the post-`---` `template.repo` payload containing `###!Q!BEGIN-QUBES-WRAPPER!Q!###` blocks).
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:11-22,31-46,79-82`):
    ```bash
        case "$line" in
            --enablerepo=*|\
            --disablerepo=*|\
            --repoid=*|\
            --releasever=*|\
            --refresh)
                OPTS+=("$line")
                ;;
            *)
                SPEC="$line"
                ;;
        esac
    ```
    ```bash
    sed -i "s~/etc/qubes/repo-templates/keys/~$repodir/keys/~" "$repodir/template.repo"
    in_wrapper=false
    line_is_filename=true
    while read -r line; do
        [[ "$line" == "###!Q!BEGIN-QUBES-WRAPPER!Q!###" ]] && in_wrapper=true && continue
        [[ "$line" == "###!Q!END-QUBES-WRAPPER!Q!###" ]] && in_wrapper=false && continue
        $in_wrapper || continue
        if $line_is_filename; then
            filename="${line:1}"
            line_is_filename=false
        else
            mkdir -p "$(dirname "$filename")"
            echo "${line:1}" | base64 -d > "$filename"
            line_is_filename=true
        fi
    done < "$repodir/template.repo"
    ```
    ```bash
            $DNF repoquery "${OPTS[@]}" --qf='...' "$SPEC"
    ```
  - **What goes wrong:**
    1. Wrapper extraction takes `filename="${line:1}"` verbatim without verifying that the path stays under `$repodir/keys/`, rejecting `..` components, or preventing symlink traversal, and passes `dirname "$filename"` to `mkdir -p` (without `--`) before writing attacker-supplied base64-decoded bytes to `"$filename"`. This grants arbitrary file creation/overwrite (and thus code execution as the UpdateVM user, who has passwordless root in default templates) even via the read-only `qubes.TemplateSearch` RPC.
    2. Although lines 11-18 restrict `OPTS` to an allowlist of five DNF flags, any other line before `---` is stored in `SPEC` and passed to `$DNF` on lines 79, 81, 93, 99, and 107 without a `--` option terminator, permitting arbitrary DNF CLI option injection (e.g., `--setopt=...`, `--config=...`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under default `qubes-core-admin/qubes-rpc-policy/90-default.policy`, neither `qubes.TemplateSearch` nor `qubes.TemplateDownload` has an `allow`/`ask` rule for non-dom0 qubes; only `dom0` (higher trust than UpdateVM) calls them via `qvm-template`.
  - Cross-boundary security impact requires a non-default qrexec policy granting a less-trusted management/GUI qube access to `qubes.TemplateSearch` or `qubes.TemplateDownload` on the UpdateVM (a supported MgmtVM workflow, cf. `qubes-core-admin/qubes/tests/integ/dom0_update.py:749`).
- **Decisive verification observation:**
  - Passing a wrapper block containing a path outside `/etc/qubes/repo-templates/keys/` (or traversing out via `..`) causes `qvm-template-repo-query query` to create and write that target file outside `$repodir/keys/`; passing a `-`-prefixed flag as the non-allowlisted line before `---` causes `$DNF` to parse it as a DNF option rather than a package spec. After a fix confining wrapper paths strictly inside `$repodir/keys/` without `..` and inserting `--` before `"$SPEC"`, both must be rejected with non-zero exit status and zero files created outside `$repodir/keys/`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Wrapper arbitrary file write (`lines 39-43`): **already reported in tracker** (`/srv/lanes/qubeswave/ref/tracker/audit/phase1/core-agent.md:24,172` as `F10 / LOW`, and patched in `/srv/lanes/qubeswave/ref/tracker/patches/qubes-core-agent-linux.patch:1147` `PATCH 07/13`), **not yet fixed upstream** in `r44` or `r43`.
  - `$SPEC` DNF option injection (`lines 19-21,79,81,93,99,107`): **new** sibling defect (not in `history.tsv` or `ref/tracker/`).
- **Other tree (`r43`) comparison:**
  - **Yes — identical vulnerable code in `r43`** at `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:11-22,31-46,79-107` (the only diff between `r43` and `r44` is line 48 `command -v`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:<script-main>` checked top hits:
    - `qubes-core-agent-linux/qubes-rpc/qubes.TemplateDownload` & `qubes.TemplateSearch`: 1-line `exec` wrappers into this script.
    - `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh` (lines 1-152), `qubes-download-dom0-updates-init.sh` (lines 1-38), `qubes-download-dom0-updates-finish.sh` (lines 1-27): no base64 wrapper extraction; note `qubes-download-dom0-updates.sh:54-57` intentionally forwards `-*` flags from dom0 into `OPTS` (also dom0-only).
  - `qubesidx.py query --tree r44 "extract files from wrapper mkdir base64 arbitrary path write template repo"` checked top hits (`qubesappmenus/receive.py:create_template`, `qopen-in-vm.c:recv_file_nowrite`, `unpack.c:process_one_file_reg`, `bind-dirs.sh:mk_parent_dirs`): no other script uses this `###!Q!BEGIN-QUBES-WRAPPER!Q!###` extraction pattern.
- **Confidence:** `low` — the arbitrary file write and option injection bugs are unambiguous in code, but under strictly default Qubes OS policies only trusted `dom0` can call `qubes.TemplateSearch`/`qubes.TemplateDownload`, making this a defense-in-depth defect unless delegated to a non-dom0 qube.

---

## LEAD Q44-G-0153-02 | qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:95 | Unquoted glob/word splitting on DNF5 mirror URLs and unrestricted `curl -L` without `--` or protocol restrictions

- **Trust boundary & call chain:**
  - `compromised sys-net (MITM on HTTP mirror or HTTP metalink) or compromised third-party mirror/repo -> UpdateVM (sys-firewall / sys-whonix)`
  - Call chain: `qubes.TemplateDownload` (`qubes-core-agent-linux/qubes-rpc/qubes.TemplateDownload:3`) -> `qvm-template-repo-query download` -> `$DNF download --url --allmirrors` (`line 93`) or `$DNF downloadurl --url --all-mirrors` (`line 107`, invoking `package-managers/dnf-plugin-downloadurl.py:140-153` with empty `urlprotocols=[]`) -> unquoted array expansion (`line 95`) -> `curl --fail --silent --continue-at "$downloaded" -L "$url" -o -` (`line 115`).
- **Attacker control, vulnerable code, and defect:**
  - A compromised mirrorlist/metalink server (or `sys-net` MITMing an HTTP metalink/mirrorlist or custom template repo) controls the mirror URLs printed by `$DNF`; even under the default HTTPS `yum.qubes-os.org` metalink, a compromised `sys-net` (MITMing plain `http://` community mirrors) or a compromised third-party mirror controls HTTP responses and `Location:` redirects consumed by `curl -L`.
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:90-127`):
    ```bash
        declare -a urls=()
        if $DNF5 && $DNF download --help | grep -q allmirrors; then
            # The smartest case. DNF5 on Fedora 41 with --allmirrors patch
            space_separated_urls="$($DNF download "${OPTS[@]}" --url --allmirrors "$SPEC")"
            readarray -d ' ' -t urls <<<"$space_separated_urls"
            urls=( $(shuf -e "${urls[@]}") )
    ...
        for url in "${urls[@]}"; do
            while true; do
                # pipe data through dd to count bytes for resuming purpose
                if curl --fail --silent --continue-at "$downloaded" -L "$url" -o - |\
                        dd bs=1M 2>"$status_file"; then
                    exit 0
                fi
    ```
  - **What goes wrong:**
    1. Line 95 `urls=( $(shuf -e "${urls[@]}") )` performs unquoted command substitution, triggering Bash word splitting and pathname glob expansion (`*`, `?`, `[...]`) in `/home/user` on DNF5 mirror URLs. Expanded local filenames or whitespace-split URL tokens are then passed directly to `curl` on line 115 (leaking directory entries via DNS/HTTP lookups or supplying `-`-prefixed tokens).
    2. Line 115 invokes `curl` without `--` before `"$url"`, without `--proto =http,https` (allowing `file://`, `ftp://`, `gopher://`, etc. if returned by DNF, since `dnf-plugin-downloadurl.py:75-79,141-148` leaves `--urlprotocols` empty), and with `-L` without `--proto-redir =http,https` or redirect target/timeout bounds (allowing a compromised mirror or `sys-net` MITMing an HTTP mirror to redirect `curl` inside `sys-firewall`/`sys-whonix` to `ftp://`/`ftps://` or UpdateVM loopback/internal HTTP endpoints such as `http://127.0.0.1:<port>/...`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes template repos fetch their metalink over HTTPS from `yum.qubes-os.org` with `repo_gpgcheck=1`, so an unprivileged `sys-net` cannot alter initial metalink URLs to inject glob characters, spaces, `-` flags, or `file://` schemes unless `yum.qubes-os.org` is compromised or a user configures an HTTP/untrusted template repository.
  - Under Qubes OS defaults, a compromised `sys-net` (MITMing an `http://` mirror from the metalink) or any compromised third-party mirror can still trigger `curl -L` redirects on line 115, though direct impact in a stock `sys-firewall` is constrained because stdout goes to `dom0` `qvm-template` (which verifies RPM GPG signatures), Tinyproxy on `127.0.0.1:8082` rejects origin-form GETs, and downstream qubes drop incoming connections by default.
- **Decisive verification observation:**
  - With a stubbed `dnf5` outputting a URL containing glob/whitespace characters (or `-`-prefixed / `file://` URLs), line 95 expands matching files in `cwd` and line 115 invokes `curl` on those expanded names or non-HTTP schemes; with an HTTP mirror returning a `302` to `ftp://` or `http://127.0.0.1:<port>/`, `curl -L` follows the redirect. After fixing line 95 (`readarray -t urls < <(printf '%s\n' "${urls[@]}" | shuf)` with `set -f` or newline-safe splitting) and adding `--proto =http,https --proto-redir =http,https --` before `"$url"` (and passing `--urlprotocols=http,https` to `dnf downloadurl`), glob expansion, option injection, and non-HTTP/redirect protocol abuse are blocked.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Line 95 unquoted glob expansion: **already reported in tracker** (`/srv/lanes/qubeswave/ref/tracker/audit/phase1/core-agent.md:24,173` as `F10 / LOW`, and patched in `/srv/lanes/qubeswave/ref/tracker/patches/qubes-core-agent-linux.patch:1279` `PATCH 08/13`), **not yet fixed upstream** in `r44` or `r43`.
  - Line 115 missing `--`, missing `--proto`/`--proto-redir`, and unrestricted `curl -L` redirect handling (plus empty `urlprotocols` in `dnf-plugin-downloadurl.py`): **new** (not in `history.tsv` or `ref/tracker/`).
- **Other tree (`r43`) comparison:**
  - **Yes — identical vulnerable code in `r43`** at `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:90-127`.
- **Cross-repo variant check (`qubesidx.py` and tree-wide grep):**
  - `qubesidx.py query --tree r44 "curl -L url download mirror unquoted glob expansion option injection"` checked top hits (`qubes.OpenURL`, `dnf-plugin-downloadurl.py`, `qvm-open-in-vm`, `qubes.Filecopy`): `qubes.OpenURL` restricts schemes to `http://|https://|ftp://` via `case` and does not invoke `curl`.
  - Tree-wide search across all 14 repos in `r44` confirmed `qvm-template-repo-query:115` is the only runtime `curl` invocation, and `qvm-template-repo-query:95` / `qvm-copy-to-vm.gnome:47` are the only two `=( $(...) )` array assignments (`qvm-copy-to-vm.gnome:47` only splits local `kdialog` D-Bus ref output).
- **Confidence:** `low` — real input-sanitization and hardening defects in network-facing UpdateVM code, but severe exploitation under stock Qubes OS defaults is constrained by HTTPS metalinks from `yum.qubes-os.org`, GPG verification in dom0, and minimal localhost HTTP attack surface in `sys-firewall`.
