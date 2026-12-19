cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
while ! grep -q FULL_EMBED_RC /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/full-embed-runner.log; do sleep 10; done
while ! grep -q RECORDS2_RC /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/index-records2.log 2>/dev/null && [ ! -s idx-full2/records.tsv ]; do sleep 10; done
grep FULL_EMBED_RC /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/full-embed-runner.log; tail -n 1 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-full-qwen3.log
venv-emb/bin/python /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/index_build.py embed idx-full2 models/Qwen3-Embedding-0.6B qwen3 --threads 24 --reuse idx-full > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-full2-qwen3.log 2>&1; echo "REUSE_EMBED_RC $?"
grep -E 'REUSED|EMBED_DONE' /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-full2-qwen3.log
bash /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/finalize_index.sh 2>&1 | tail -n 6
