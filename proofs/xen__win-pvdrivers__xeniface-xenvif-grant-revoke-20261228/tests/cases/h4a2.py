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

CASE = {
    "name": "h4a2_tx_extra_clang_unsigned",
    "source": "h4a_xenvif_tx_controller_revoke.c",
    "cc": "clang",
    "cflags": [
        "-Wno-error=unused-but-set-variable",
        "-fsanitize=unsigned-integer-overflow",
        "-fno-sanitize-recover=unsigned-integer-overflow",
    ],
    "revs": [
        {"label": "before-revoke", "git": "repo-xenvif", "rev": "c042e3b"},
        {"label": "after-revoke", "git": "repo-xenvif", "rev": "patched"},
    ],
    "extract": EXTRACT,
    "scenarios": [
        "poll_extra_revoke_ok",
        "poll_extra_revoke_fails",
        "poll_batch_revoke_ok",
        "poll_batch_revoke_fails",
    ],
    "expected": {
        "before-revoke": {
            "poll_extra_revoke_ok": "OK",
            "poll_extra_revoke_fails": "ASAN:heap-use-after-free",
            "poll_batch_revoke_ok": "OK",
            "poll_batch_revoke_fails": "ASAN:heap-use-after-free",
        },
        "after-revoke": {
            "poll_extra_revoke_ok": "OK",
            "poll_extra_revoke_fails": "OK",
            "poll_batch_revoke_ok": "OK",
            "poll_batch_revoke_fails": "OK",
        },
    },
}
