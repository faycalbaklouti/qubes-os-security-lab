#!/usr/bin/env python3
import os, subprocess, sys
WT = sys.argv[1]
ENV = dict(os.environ, GIT_AUTHOR_NAME="faycalbaklouti", GIT_AUTHOR_EMAIL="uugzozefng@proton.me",
           GIT_COMMITTER_NAME="faycalbaklouti", GIT_COMMITTER_EMAIL="uugzozefng@proton.me",
           GIT_AUTHOR_DATE="2026-12-12T09:00:00+0000", GIT_COMMITTER_DATE="2026-12-12T09:00:00+0000")
def rep(path, old, new):
    p = os.path.join(WT, path); t = open(p).read()
    assert t.count(old) == 1, (path, old[:80], t.count(old))
    open(p, "w").write(t.replace(old, new, 1))
F = "drivers/net/xen-netback/netback.c"
rep(F, """static void xenvif_ctrl_action(struct xenvif *vif)
{
	for (;;) {""", """static int xenvif_ctrl_action(struct xenvif *vif)
{
	for (;;) {""")
rep(F, """		if (req_cons == req_prod)
			break;

		while (req_cons != req_prod) {
			struct xen_netif_ctrl_request req;""", """		if (req_cons == req_prod)
			break;

		if (RING_REQUEST_PROD_OVERFLOW(&vif->ctrl, req_prod)) {
			netdev_err(vif->dev,
				   "Impossible number of control requests: req_prod %u, req_cons %u\\n",
				   req_prod, req_cons);
			return -EINVAL;
		}

		while (req_cons != req_prod) {
			struct xen_netif_ctrl_request req;""")
rep(F, """		vif->ctrl.req_cons = req_cons;
		vif->ctrl.sring->req_event = req_cons + 1;
	}
}
""", """		vif->ctrl.req_cons = req_cons;
		vif->ctrl.sring->req_event = req_cons + 1;
	}

	return 0;
}
""")
rep(F, """	while (xenvif_ctrl_work_todo(vif)) {
		xenvif_ctrl_action(vif);
		eoi_flag = 0;""", """	while (xenvif_ctrl_work_todo(vif)) {
		/* No EOI for a broken frontend: its event channel stays masked. */
		if (xenvif_ctrl_action(vif))
			return IRQ_HANDLED;
		eoi_flag = 0;""")
subprocess.run(["git", "-C", WT, "commit", "-qa", "-F", "-"], text=True, env=ENV, check=True, input="""\
xen-netback: check the control ring producer index

xenvif_ctrl_action() takes req_prod from the shared control ring and
processes requests until req_cons reaches it. Unlike the TX ring,
nothing checks that req_prod is within one ring size of the responses
already produced. A frontend that sets req_prod to req_cons - 1 and
sends one event makes the backend's control interrupt thread process
2^32 - 1 requests, reading the same 64 slots over and over and
overwriting the response ring each time.

Reject such a producer index with RING_REQUEST_PROD_OVERFLOW() and do
not send the late EOI, so the control event channel of that frontend
stays masked until it reconnects.

Fixes: 4e15ee2cb46f ("xen-netback: add control ring boilerplate")
""")
