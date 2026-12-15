#!/usr/bin/env python3
import pathlib
import subprocess

WORK = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work")
PATCH_DIR = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/patches")
WORK.mkdir(parents=True, exist_ok=True)
PATCH_DIR.mkdir(parents=True, exist_ok=True)

repo = WORK / "qubes-core-qrexec"
if repo.exists():
    subprocess.run(["rm", "-rf", str(repo)], check=True)

subprocess.run([
    "git", "clone", "--no-hardlinks", "/srv/qubes-lab/repos/qubes-core-qrexec", str(repo)
], check=True)
# Fetch the upstream origin/main ref from the shared repo's remotes/origin/main
subprocess.run([
    "git", "-C", str(repo), "fetch", "/srv/qubes-lab/repos/qubes-core-qrexec",
    "refs/remotes/origin/main:refs/remotes/upstream/main"
], check=True)
base_sha = subprocess.check_output(
    ["git", "-C", str(repo), "rev-parse", "refs/remotes/upstream/main"], text=True
).strip()
assert base_sha == "af105736920a03d5ad1baa4c0406c67578404d20", f"unexpected base {base_sha}"

subprocess.run(["git", "-C", str(repo), "checkout", "-B", "fix/u17-02-validateparser-bounds", base_sha], check=True)

parser_py = repo / "qrexec" / "policy" / "parser.py"
src = parser_py.read_text(encoding="utf-8")

old_vp = """    def resolve_filepath(
        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
    ) -> Tuple[TextIO, pathlib.PurePath]:
        path = self.resolve_path(included_path)
        if path in self.overrides:
            if self.overrides[path] is None:
                raise exc.PolicySyntaxError(
                    filepath,
                    lineno,
                    "including a file that will be removed: {}".format(path),
                )
            return io.StringIO(self.overrides[path]), path
        return super().resolve_filepath(
            included_path, filepath=filepath, lineno=lineno
        )"""

new_vp = """    def _validate_included_path(
        self,
        path: pathlib.Path,
        included_path: pathlib.PurePosixPath,
        *,
        filepath,
        lineno,
    ) -> None:
        if filepath not in self.overrides:
            return
        assert self.policy_path is not None
        base_path = pathlib.Path(self.policy_path).resolve()
        if base_path not in path.parents:
            raise exc.PolicySyntaxError(
                filepath,
                lineno,
                "invalid path {}, only paths inside {policypath} "
                "are allowed".format(
                    included_path, policypath=self.policy_path
                ),
            )

    def resolve_filepath(
        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
    ) -> Tuple[TextIO, pathlib.PurePath]:
        path = self.resolve_path(included_path)
        self._validate_included_path(
            path, included_path, filepath=filepath, lineno=lineno
        )
        if path in self.overrides:
            if self.overrides[path] is None:
                raise exc.PolicySyntaxError(
                    filepath,
                    lineno,
                    "including a file that will be removed: {}".format(path),
                )
            return io.StringIO(self.overrides[path]), path
        return super().resolve_filepath(
            included_path, filepath=filepath, lineno=lineno
        )

    def resolve_dirpath(
        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
    ) -> pathlib.Path:
        path = self.resolve_path(included_path)
        self._validate_included_path(
            path, included_path, filepath=filepath, lineno=lineno
        )
        return super().resolve_dirpath(
            included_path, filepath=filepath, lineno=lineno
        )"""

assert src.count(old_vp) == 1, "ValidateParser block mismatch"
src = src.replace(old_vp, new_vp, 1)
parser_py.write_text(src, encoding="utf-8")

admin_test = repo / "qrexec" / "tests" / "policy" / "admin.py"
tsrc = admin_test.read_text(encoding="utf-8")

extra_tests = r'''

def test_api_replace_rejects_out_of_bounds_includes(policy_dir, api):
    outside_file = policy_dir.parent / "dom0_secret.txt"
    outside_file.write_text("TOKEN_1 TOKEN_2 SECRET_TOKEN_3\n")
    outside_dir = policy_dir.parent / "outside.d"
    outside_dir.mkdir()
    (outside_dir / "10-ext.policy").write_text("rpc.Name * * * deny\n")

    with pytest.raises(PolicyAdminSyntaxException) as exc_info:
        api.handle_request(
            "policy.Replace",
            "30-test",
            f"new\n!include-service rpc.Name * {outside_file}\n".encode(),
        )
    assert "SECRET_TOKEN_3" not in str(exc_info.value)
    assert "only paths inside" in str(exc_info.value)

    (policy_dir / "50-svc.policy").write_text(
        "!include-service rpc.Name * include/svc-inc\n"
    )
    (policy_dir / "include/svc-inc").write_text("@anyvm @anyvm deny\n")
    with pytest.raises(PolicyAdminSyntaxException) as exc_info2:
        api.handle_request(
            "policy.include.Replace",
            "svc-inc",
            b"any\n!include ../dom0_secret.txt\n",
        )
    assert "SECRET_TOKEN_3" not in str(exc_info2.value)
    assert "only paths inside" in str(exc_info2.value)

    symlink_inc = policy_dir / "include/ext-link"
    symlink_inc.symlink_to(outside_file)
    with pytest.raises(PolicyAdminSyntaxException) as exc_info3:
        api.handle_request(
            "policy.Replace",
            "30-link",
            b"new\n!include include/ext-link\n",
        )
    assert "SECRET_TOKEN_3" not in str(exc_info3.value)
    assert "only paths inside" in str(exc_info3.value)
    symlink_inc.unlink()

    with pytest.raises(PolicyAdminSyntaxException, match="only paths inside"):
        api.handle_request(
            "policy.Replace", "30-dir", b"new\n!include-dir ../outside.d\n"
        )
    assert not (policy_dir / "30-dir.policy").exists()

    with pytest.raises(PolicyAdminSyntaxException, match="only paths inside"):
        api.handle_request(
            "policy.Replace", "30-selfdir", b"new\n!include-dir .\n"
        )
    assert not (policy_dir / "30-selfdir.policy").exists()


def test_api_replace_preserves_existing_external_includes(policy_dir, api):
    outside_policy = policy_dir.parent / "external.policy"
    outside_policy.write_text("rpc.External * * * deny\n")
    outside_dir = policy_dir.parent / "external.d"
    outside_dir.mkdir()
    (outside_dir / "10-ext.policy").write_text("rpc.ExtDir * * * deny\n")

    custom_dir = policy_dir / "custom.d"
    custom_dir.mkdir()
    (custom_dir / "10-custom.policy").write_text("rpc.Custom * * * deny\n")

    (policy_dir / "20-local.policy").write_text(
        f"!include {outside_policy}\n"
        f"!include-dir {outside_dir}\n"
        "!include-dir custom.d\n"
    )
    (policy_dir / "21-symlink.policy").symlink_to(outside_policy)

    # Editing an unrelated policy file (as qubes-global-config or
    # qubes-policy-editor-gui does) keeps working with pre-existing external
    # includes, external !include-dir, symlinks, and drop-in subdirectories.
    api.handle_request(
        "policy.Replace", "50-config-usb", b"new\nrpc.Usb * * * ask\n"
    )
    assert (policy_dir / "50-config-usb.policy").read_text() == (
        "rpc.Usb * * * ask\n"
    )

    # A new policy file may also reference a drop-in subdirectory inside
    # policy_path.
    api.handle_request(
        "policy.Replace", "30-custom-dir", b"new\n!include-dir custom.d\n"
    )
    assert (policy_dir / "30-custom-dir.policy").read_text() == (
        "!include-dir custom.d\n"
    )
'''

assert tsrc.endswith('        api.handle_request("policy.GetFiles", "service+param", b"")\n')
admin_test.write_text(tsrc + extra_tests, encoding="utf-8")

msg = """policy: restrict ValidateParser includes in overrides to policy_path

PolicyAdmin restricts target files to policy_path and
policy_path/include, but ValidateParser resolved !include,
!include-service, and !include-dir directives inside newly submitted
overrides without checking that the resolved target stayed within
policy_path. A Policy Admin RPC request could therefore point an
override at files outside policy_path and receive parser errors
containing tokens from those files, or recurse with !include-dir . .

Validate resolved include targets for files present in self.overrides so
they stay strictly inside policy_path (allowing drop-in subdirectories
such as custom.d while rejecting paths outside policy_path and
policy_path itself). Leave directives in pre-existing on-disk policy
files untouched so local dom0 administrators using external !include,
!include-dir, or symlinked policy files can still save unrelated files
through qubes-global-config and qubes-policy-editor-gui.
"""

env = {
    "GIT_AUTHOR_NAME": "faycalbaklouti",
    "GIT_AUTHOR_EMAIL": "133955468+faycalbaklouti@users.noreply.github.com",
    "GIT_COMMITTER_NAME": "faycalbaklouti",
    "GIT_COMMITTER_EMAIL": "133955468+faycalbaklouti@users.noreply.github.com",
    "PATH": "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin",
}
subprocess.run(["git", "-C", str(repo), "add", "qrexec/policy/parser.py", "qrexec/tests/policy/admin.py"], check=True, env=env)
subprocess.run(["git", "-C", str(repo), "-c", "commit.gpgsign=false", "commit", "-m", msg], check=True, env=env)

sha = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"], text=True).strip()
tree = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD^{tree}"], text=True).strip()
parent = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD^"], text=True).strip()

patch = subprocess.check_output(["git", "-C", str(repo), "format-patch", "-1", "--stdout", "HEAD"], text=True)
(PATCH_DIR / "finding-02-qubes-core-qrexec.patch").write_text(patch, encoding="utf-8")
subprocess.run([
    "git", "-C", str(repo), "bundle", "create",
    str(PATCH_DIR / "finding-02-qubes-core-qrexec.bundle"),
    f"{base_sha}..HEAD"
], check=True)

print(f"COMMIT={sha}")
print(f"TREE={tree}")
print(f"PARENT={parent}")
print("=== PATCH ===")
print(patch)
