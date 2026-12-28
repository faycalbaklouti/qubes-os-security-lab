EXTRACT = [
    {"inc": "fragment_id.inc", "path": "src/xenvif/transmitter.c", "kind": "define", "name": "XENVIF_TRANSMITTER_MAXIMUM_FRAGMENT_ID"},
    {"inc": "fragment_type.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_FRAGMENT_TYPE"},
    {"inc": "fragment.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_FRAGMENT"},
    {"inc": "state.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_STATE"},
    {"inc": "ring_size.inc", "path": "src/xenvif/transmitter.c", "kind": "define", "name": "XENVIF_TRANSMITTER_RING_SIZE"},
    {"inc": "buffer.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_BUFFER"},
    {"inc": "mc_type.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_MULTICAST_CONTROL_TYPE"},
    {"inc": "mc.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_MULTICAST_CONTROL"},
    {"inc": "ring.inc", "path": "src/xenvif/transmitter.c", "kind": "struct", "name": "_XENVIF_TRANSMITTER_RING"},
    {"inc": "transmitter_struct.inc", "path": "src/xenvif/transmitter.c", "kind": "rawstruct", "name": "_XENVIF_TRANSMITTER"},
    {"inc": "controller_struct.inc", "path": "src/xenvif/controller.c", "kind": "rawstruct", "name": "_XENVIF_CONTROLLER"},
    {"inc": "tx_poll.inc", "path": "src/xenvif/transmitter.c", "kind": "function", "name": "TransmitterRingPoll"},
    {"inc": "tx_disconnect.inc", "path": "src/xenvif/transmitter.c", "kind": "function", "name": "__TransmitterRingDisconnect"},
    {"inc": "ctrl_disconnect.inc", "path": "src/xenvif/controller.c", "kind": "function", "name": "ControllerDisconnect"},
    {"inc": "ctrl_sethashkey.inc", "path": "src/xenvif/controller.c", "kind": "function", "name": "ControllerSetHashKey"},
    {"inc": "ctrl_sethashmapping.inc", "path": "src/xenvif/controller.c", "kind": "function", "name": "ControllerSetHashMapping"},
]

SCENARIOS = [
    "poll_buffer_revoke_ok",
    "poll_buffer_revoke_fails",
    "poll_packet_revoke_ok",
    "poll_packet_revoke_fails",
    "poll_multipkt_revoke_ok",
    "poll_multipkt_revoke_fails",
    "poll_batch_revoke_ok",
    "poll_batch_revoke_fails",
    "poll_extra_revoke_ok",
    "poll_extra_revoke_fails",
    "tx_disconnect_revoke_ok",
    "tx_disconnect_revoke_fails",
    "ctrl_disconnect_revoke_ok",
    "ctrl_disconnect_revoke_fails",
    "hashkey_revoke_ok",
    "hashkey_revoke_fails",
    "hashkey_respfail_revoke_ok",
    "hashkey_respfail_revoke_fails",
    "hashkey_putfail_revoke_ok",
    "hashkey_putfail_revoke_fails",
    "hashkey_permitfail",
    "hashkey_allocfail",
    "hashmap_revoke_ok",
    "hashmap_revoke_fails",
    "hashmap_respfail_revoke_ok",
    "hashmap_respfail_revoke_fails",
    "hashmap_putfail_revoke_ok",
    "hashmap_putfail_revoke_fails",
    "hashmap_permitfail",
    "hashmap_allocfail",
    "hashmap_sizefail",
]

CASE = {
    "name": "h4a_tx_controller_revoke",
    "source": "h4a_xenvif_tx_controller_revoke.c",
    "cflags": ["-Wno-error=unused-but-set-variable"],
    "revs": [
        {"label": "before-revoke", "git": "repo-xenvif", "rev": "c042e3b"},
        {"label": "after-revoke", "git": "repo-xenvif", "rev": "patched"},
    ],
    "extract": EXTRACT,
    "scenarios": SCENARIOS,
    "expected": {
        "before-revoke": {
            sc: ("ASAN:heap-use-after-free" if sc.endswith("_revoke_fails") else "OK")
            for sc in SCENARIOS
        },
        "after-revoke": {
            sc: "OK" for sc in SCENARIOS
        },
    },
}
