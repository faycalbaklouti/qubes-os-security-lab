import os
L = "/srv/qubes-lab/runs/completion-20261212/MV2-T/drafts"
pairs = [("final/243.md", "traces/traces-243.md", "mirage__qubes-mirage-firewall__243/comment.md"),
         ("final/244.md", "traces/traces-244-comment.md", "mirage__qubes-mirage-firewall__244/comment.md"),
         ("final/dh14.md", "traces/traces-dh14.md", "palainp__qubes-mirage-dnshole__14/comment.md")]
for src, tr, dst in pairs:
    body = open(os.path.join(L, src)).read()
    traces = "Full traces of the runs above (verbatim; only lab host names removed):\n\n" + open(os.path.join(L, tr)).read().strip()
    body = body.replace("PLACEHOLDER-TRACES", traces)
    assert "PLACEHOLDER" not in body, dst
    os.makedirs(os.path.dirname(os.path.join(L, dst)), exist_ok=True)
    open(os.path.join(L, dst), "w").write(body)
    print(dst, len(body), body.count("<details>"), body.count("</details>"), body.rstrip().endswith("Written with AI assistance."))
for src, dst in (("242-close.md", "mirage__qubes-mirage-firewall__242/close.md"), ("dh13-close.md", "palainp__qubes-mirage-dnshole__13/close.md")):
    os.makedirs(os.path.dirname(os.path.join(L, dst)), exist_ok=True)
    open(os.path.join(L, dst), "w").write(open(os.path.join(L, src)).read())
    print(dst, len(open(os.path.join(L, dst)).read()))
