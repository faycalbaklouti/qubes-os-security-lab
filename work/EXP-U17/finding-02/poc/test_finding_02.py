import pytest
from qrexec.policy.admin import PolicyAdmin, PolicyAdminSyntaxException

def test_policy_admin_rejects_out_of_bounds_includes(tmp_path):
    policy_dir = tmp_path / "policy.d"
    (policy_dir / "include").mkdir(parents=True)
    outside_secret = tmp_path / "dom0_secret.txt"
    outside_secret.write_text("SECRET_TOKEN_1 SECRET_TOKEN_2 SECRET_TOKEN_3\n")
    outside_dir = tmp_path / "outside.d"
    outside_dir.mkdir()
    (outside_dir / "10-rogue.policy").write_text("qubes.Test * @anyvm @anyvm allow\n")

    admin = PolicyAdmin(policy_dir)

    with pytest.raises(PolicyAdminSyntaxException) as exc1:
        admin.handle_request(
            "policy.Replace",
            "30-test",
            b"new\n!include-service qubes.Test * ../dom0_secret.txt\n",
        )
    assert "SECRET_TOKEN" not in str(exc1.value), f"Leaked outside file token: {exc1.value}"
    assert "only paths inside the directories" in str(exc1.value)

    (policy_dir / "50-app.policy").write_text("!include-service my.App * include/app-rules\n")
    (policy_dir / "include/app-rules").write_text("@anyvm @anyvm deny\n")
    with pytest.raises(PolicyAdminSyntaxException) as exc2:
        admin.handle_request(
            "policy.include.Replace",
            "app-rules",
            b"any\n!include ../dom0_secret.txt\n",
        )
    assert "SECRET_TOKEN" not in str(exc2.value)
    assert "only paths inside the directories" in str(exc2.value)

    with pytest.raises(PolicyAdminSyntaxException) as exc3:
        admin.handle_request(
            "policy.Replace",
            "30-dir",
            b"new\n!include-dir ../outside.d\n",
        )
    assert "only paths inside the directories" in str(exc3.value)
    assert not (policy_dir / "30-dir.policy").exists()

    (policy_dir / "include/valid-inc").write_text("qubes.Test * @anyvm @anyvm deny\n")
    admin.handle_request(
        "policy.Replace",
        "30-valid",
        b"new\n!include include/valid-inc\n",
    )
    assert (policy_dir / "30-valid.policy").is_file()
