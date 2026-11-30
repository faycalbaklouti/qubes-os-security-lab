
import pathlib, sys
p = pathlib.Path("drivers/net/xen-netback/netback.c")
s = p.read_text()
old1 = """		if (req_cons == req_prod)
			break;

		while (req_cons != req_prod) {
			struct xen_netif_ctrl_request req;
"""
new1 = """		if (req_cons == req_prod)
			break;

		if (RING_REQUEST_PROD_OVERFLOW(&vif->ctrl, req_prod)) {
			netdev_err(vif->dev,
				   "Impossible number of control requests: req_prod %u, req_cons %u, size %u\\n",
				   req_prod, req_cons, RING_SIZE(&vif->ctrl));
			vif->disabled = true;
			xenvif_carrier_off(vif);
			break;
		}

		while (req_cons != req_prod) {
			struct xen_netif_ctrl_request req;
"""
old2 = "\twhile (xenvif_ctrl_work_todo(vif)) {\n\t\txenvif_ctrl_action(vif);\n"
new2 = "\twhile (xenvif_ctrl_work_todo(vif) && !vif->disabled) {\n\t\txenvif_ctrl_action(vif);\n"
assert s.count(old1) == 1 and s.count(old2) == 1, (s.count(old1), s.count(old2))
s = s.replace(old1, new1).replace(old2, new2)
p.write_text(s)
print("netback edited")
