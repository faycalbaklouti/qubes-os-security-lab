# Defects proven in EXP-U46's original patch (b7290b44)

Both defects were reproduced against `EXP-U46/finding-01/patch/0001-api-refuse-symlinks-in-repo-artifact.patch` (`b7290b44`) inside the real openSUSE Leap 15.6 `openQA` + `apache2` container (`raw-logs/openqa-three-arm-e2e.log`):

1. **Production regression on Arch Linux PR repos:** Real `QubesOS/qubes-core-qrexec` `devel:publish:repo` artifact (job `18935130851`, 9.5 MB) contains two legitimate symlinks created by `repo-add` in `qubes-continuous-integration/scripts/combine-and-sign-repo`:
   - `repo/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz`
   - `repo/vm/archlinux/pkgs/qubes-test.files -> qubes-test.files.tar.gz`
   EXP-U46's patch (`find repo_dir -type l`) rejected `real-core-qrexec` with `HTTP 400 symlinks are not allowed in the repo artifact` and posted 0 openQA jobs.

2. **Security bypass via non-zero `unzip` exit code:** EXP-U46's patch creates `repo_dir` directly inside `TARGET_REPO_DIR` and runs `subprocess.check_output(['unzip', '-q', f.name, '-d', repo_dir])` without `try/finally` cleanup before calling `find`. When an archive contains symlink `leak_db.txt -> /etc/openqa/database.ini` followed by `leak_db.txt/trigger_rc2`, Info-ZIP `unzip 6.00` extracts `leak_db.txt`, then fails with exit status 2 (`checkdir error: ... exists but is not directory`). `CalledProcessError` bypasses `find` and `shutil.rmtree(repo_dir)`, leaving `leak_db.txt -> /etc/openqa/database.ini` live inside `/var/lib/openqa/factory/repo/<buildid>/` (served with HTTP 200 by `openqa-webui-daemon`).
