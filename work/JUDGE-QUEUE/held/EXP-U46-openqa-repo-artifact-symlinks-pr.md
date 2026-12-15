# EXP-U46-openqa-repo-artifact-symlinks-pr: withdrawn by verification lane EXP-U46-ver

Lane EXP-U46-ver, 14 Dec 2026 (run on `ai-gateway/gemini/gemini-4-neon` after `anthropic/claude-fable-5-2` declined the turn).

Why withdrawn: commit `b7290b44` in EXP-U46's bundle failed end-to-end verification in two ways (`/srv/qubes-lab/runs/completion-20261212/EXP-U46-ver/raw-logs/openqa-three-arm-e2e.log`):
1. **Breaks real production Arch Linux PR artifacts:** real `QubesOS/qubes-core-qrexec` `devel:publish:repo` artifact (job `18935130851`) contains legitimate Arch `repo-add` symlinks (`qubes-test.db -> qubes-test.db.tar.gz`, `qubes-test.files -> qubes-test.files.tar.gz`), which `b7290b44` rejects with HTTP 400.
2. **Bypassable:** a ZIP with symlink `leak_db.txt -> /etc/openqa/database.ini` followed by `leak_db.txt/trigger_rc2` causes `unzip` to exit 2 after extracting the symlink; `CalledProcessError` skips `find` and `shutil.rmtree`, leaving the symlink published in `/var/lib/openqa/factory/repo/<buildid>/`.

What replaces it: `items/EXP-U46-ver-openqa-repo-artifact-unpack-pr.json` (same confirmed `sec:low` finding, reworked commit `f6e79b1dc0cc948ab9257554a24c72f44915bf1c` tested 3-arm end-to-end against real openSUSE Leap 15.6 `openQA` + `apache2` + real production artifacts).

Nothing was posted for this item.
