import importlib.util
import subprocess
import sys
import types

sys.modules["qubesdb"] = types.SimpleNamespace(QubesDB=lambda: None)
spec = importlib.util.spec_from_file_location("agent_firewall", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

entries = {"/connected-ips": sys.argv[2].encode(), "/connected-ips6": b""}


class FakeQdb:
    def read(self, path):
        return entries.get(path)


class Worker(module.NftablesWorker):
    def run_nft(self, nft_input):
        if nft_input.startswith("flush"):
            print("nft input from update_connected_ips(4):")
            print(nft_input, end="")
        super().run_nft(nft_input)


worker = Worker()
worker.qdb = FakeQdb()
worker.init()
worker.update_connected_ips(4)
print("resulting chains:")
for chain in ("prerouting", "postrouting"):
    out = subprocess.run(
        ["nft", "list", "chain", "ip", "qubes-firewall", chain],
        check=True, capture_output=True, text=True,
    ).stdout
    print("".join(l + "\n" for l in out.splitlines() if "saddr" in l or "daddr" in l), end="")
