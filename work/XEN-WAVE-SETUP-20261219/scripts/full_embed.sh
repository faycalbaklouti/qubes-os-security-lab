cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 16 | tail -n 1
venv-emb/bin/python /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/index_build.py embed idx-full models/Qwen3-Embedding-0.6B qwen3 --threads 24 > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-full-qwen3.log 2>&1; echo "FULL_EMBED_RC $?"
tail -n 1 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-full-qwen3.log
