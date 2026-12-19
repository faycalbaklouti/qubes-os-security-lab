cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 16 | tail -n 1
[ -d venv-emb ] || python3 -m venv venv-emb
venv-emb/bin/pip install -q --index-url https://download.pytorch.org/whl/cpu torch > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/emb-pip.log 2>&1 && echo TORCH_OK || { tail -n 5 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/emb-pip.log; echo TORCH_FAIL; }
venv-emb/bin/pip install -q "transformers>=4.51,<5" numpy einops huggingface_hub safetensors >> /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/emb-pip.log 2>&1 && echo TF_OK || { tail -n 5 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/emb-pip.log; echo TF_FAIL; }
venv-emb/bin/python - <<'PY'
import json
from huggingface_hub import snapshot_download, model_info
out = {}
for repo in ("jinaai/jina-embeddings-v2-base-code", "Qwen/Qwen3-Embedding-0.6B", "jinaai/jina-bert-v2-qk-post-norm"):
    info = model_info(repo)
    path = snapshot_download(repo, revision=info.sha, local_dir="models/" + repo.split("/")[1])
    out[repo] = {"sha": info.sha, "license": (info.card_data or {}).get("license") if info.card_data else None, "path": path}
    print("MODEL", repo, info.sha, out[repo]["license"])
json.dump(out, open("models/models.json", "w"), indent=1)
PY
venv-emb/bin/python -c "import torch, transformers; print('VERSIONS torch', torch.__version__, 'transformers', transformers.__version__, 'threads', torch.get_num_threads())"
echo EMB_SETUP_DONE
