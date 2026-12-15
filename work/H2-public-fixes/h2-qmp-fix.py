p = "tools/libs/light/libxl_qmp.c"
s = open(p).read()
old = """        if (id != ev->id) {
            LOGD(ERROR, ev->domid,
                 "Message from QEMU with unexpected id %d: %s",
                 id, JSON(resp));
            return ERROR_PROTOCOL_ERROR_QMP;
        }
"""
new = """        if (id != ev->id) {
            LOGD(ERROR, ev->domid,
                 "Message from QEMU with unexpected id %d: %s",
                 id, JSON(resp));
            return ERROR_PROTOCOL_ERROR_QMP;
        }

        /*
         * QEMU can't have replied to a command which hasn't been fully
         * sent yet.
         */
        if (ev->tx_buf ||
            (ev->state == qmp_state_waiting_reply && ev->msg)) {
            LOGD(ERROR, ev->domid,
                 "Reply from QEMU to a command not yet sent: %s",
                 JSON(resp));
            return ERROR_PROTOCOL_ERROR_QMP;
        }
"""
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
print("patched")
