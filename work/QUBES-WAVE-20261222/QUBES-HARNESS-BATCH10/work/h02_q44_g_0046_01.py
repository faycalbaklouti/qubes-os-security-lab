import sys
import os
import tempfile
import pathlib

TREES = {
    "r44": "<lanes>/qubeswave/trees/r44/qubes-core-qrexec",
    "r43": "<lanes>/qubeswave/trees/r43/qubes-core-qrexec",
}

def run_tree(tag, path):
    print(f"================ TREE: {tag} ({path}) ================")
    for mod in list(sys.modules):
        if mod == "qrexec" or mod.startswith("qrexec."):
            del sys.modules[mod]
    sys.path.insert(0, path)
    try:
        from qrexec.policy.admin import PolicyAdmin
        from qrexec.policy import parser

        with tempfile.TemporaryDirectory(prefix=f"h02_{tag}_") as td:
            tdp = pathlib.Path(td)
            pdir = tdp / "policy.d"
            idir = pdir / "include"
            pdir.mkdir()
            idir.mkdir()
            (pdir / "90-base.policy").write_text("qubes.Test * @anyvm @anyvm deny\n")
            (pdir / "40-ref.policy").write_text("!include-service test.Ref * include/my-inc\n")
            (idir / "my-inc").write_text("work @anyvm deny\n")

            outside = tdp / "outside"
            outside.mkdir()
            f_2col = outside / "two_col.txt"
            f_2col.write_text("TOPSECRET_2COL extra_col\n")
            f_4col_badsvc = outside / "four_col_badsvc.txt"
            f_4col_badsvc.write_text("SECRET_TOKEN_LINE1 arg src dst allow\n")
            f_4col_badact = outside / "four_col_badact.txt"
            f_4col_badact.write_text("valid.Svc * work vault SECRET_ACTION_TOKEN\n")
            f_svc_3col = outside / "svc_3col.txt"
            f_svc_3col.write_text("SECRET_SRC_TOKEN dst allow\n")
            f_invalid_utf8 = outside / "binary.bin"
            f_invalid_utf8.write_bytes(b"\xff\xfe\xfd\n")
            secret_dir = outside / "sub_policy_dir"
            secret_dir.mkdir()
            (secret_dir / "10-leak.policy").write_text("valid.Svc * work vault DIR_SECRET_ACT\n")
            valid_outside = outside / "valid_comment_only.txt"
            valid_outside.write_text("qubes.FromOutside * work vault allow\n")
            missing_file = outside / "does_not_exist.txt"

            pa = PolicyAdmin(policy_path=pdir)
            rel_4col = os.path.relpath(f_4col_badact, pdir)
            cases = [
                ("ABS_INCLUDE_2COL", "policy.Replace", "30-probe", f"any\n!include {f_2col}\n".encode()),
                ("ABS_INCLUDE_4COL_BADSVC", "policy.Replace", "30-probe", f"any\n!include {f_4col_badsvc}\n".encode()),
                ("ABS_INCLUDE_4COL_BADACT", "policy.Replace", "30-probe", f"any\n!include {f_4col_badact}\n".encode()),
                ("REL_INCLUDE_4COL_BADACT", "policy.Replace", "30-probe", f"any\n!include {rel_4col}\n".encode()),
                ("ABS_INCLUDE_MISSING", "policy.Replace", "30-probe", f"any\n!include {missing_file}\n".encode()),
                ("ABS_INCLUDE_BINARY", "policy.Replace", "30-probe", f"any\n!include {f_invalid_utf8}\n".encode()),
                ("ABS_INCLUDE_VALID_RULES", "policy.Replace", "30-probe", f"any\n!include {valid_outside}\n".encode()),
                ("ABS_INCLUDE_SVC_3COL", "policy.Replace", "30-probe2", f"any\n!include-service test.Svc * {f_svc_3col}\n".encode()),
                ("ABS_INCLUDE_DIR_LEAK", "policy.Replace", "30-probe3", f"any\n!include-dir {secret_dir}\n".encode()),
                ("ABS_INCLUDE_DIR_MISSING", "policy.Replace", "30-probe4", f"any\n!include-dir {missing_file}\n".encode()),
                ("INCLUDE_REPLACE_NESTED", "policy.include.Replace", "my-inc", f"any\n!include {f_svc_3col}\n".encode()),
            ]

            for name, method, arg, payload in cases:
                try:
                    out = pa.handle_request(method, arg, payload)
                    print(f"CASE {name:26s} | ACCEPTED (out={out!r}) | file_written={(pdir / (arg + '.policy')).exists()}")
                except Exception as exc:
                    msg = str(exc).replace("\n", " | ")
                    leaked = any(tok in msg for tok in ("SECRET_TOKEN_LINE1", "SECRET_ACTION_TOKEN", "SECRET_SRC_TOKEN", "DIR_SECRET_ACT", "TOPSECRET_2COL"))
                    print(f"CASE {name:26s} | {type(exc).__name__}: {msg} | leaked_content={leaked}")

            fp = parser.FilePolicy(policy_path=pdir)
            services = [r.service for r in fp.rules]
            print(f"FILEPOLICY_LOADED_AFTER_PERSIST: rules={len(fp.rules)} services={services}")
    finally:
        sys.path.pop(0)

if __name__ == "__main__":
    for tag, p in TREES.items():
        run_tree(tag, p)
