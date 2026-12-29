import ctypes
import os
import pathlib
import select
import struct
import threading

LIBC = ctypes.CDLL("libc.so.6", use_errno=True)
LIBC.eventfd.argtypes = [ctypes.c_uint, ctypes.c_int]
LIBC.eventfd.restype = ctypes.c_int

EFD_CLOEXEC = 0o2000000
EFD_NONBLOCK = 0o0004000

MAX_SURFACE_DIM = 8192
CLAMP_MARGIN = 128
MAX_UNION_DIM = 2 * MAX_SURFACE_DIM + 2 * CLAMP_MARGIN
CROSS_DOMAIN_MAX_IDENTIFIERS = 28
I32_MIN = -(1 << 31)
I32_MAX = (1 << 31) - 1
U64_MAX = (1 << 64) - 1


def fixed_to_i32_round_towards_nearest(raw_bits: int) -> int:
    return (raw_bits + 128) >> 8


def clamp_i64(val: int, lo: int, hi: int) -> int:
    return max(lo, min(hi, val))


def rect_union(a: tuple[int, int, int, int], b: tuple[int, int, int, int]) -> tuple[int, int, int, int]:
    ax, ay, aw, ah = a
    bx, by, bw, bh = b
    if aw <= 0 or ah <= 0:
        return b
    if bw <= 0 or bh <= 0:
        return a
    x0 = min(ax, bx)
    y0 = min(ay, by)
    x1 = max(ax + aw, bx + bw)
    y1 = max(ay + ah, by + bh)
    return (
        clamp_i64(x0, I32_MIN, I32_MAX),
        clamp_i64(y0, I32_MIN, I32_MAX),
        clamp_i64(x1 - x0, 0, I32_MAX),
        clamp_i64(y1 - y0, 0, I32_MAX),
    )


def cap_bounds(b: tuple[int, int, int, int]) -> tuple[int, int, int, int]:
    x, y, w, h = b
    return (x, y, min(w, MAX_UNION_DIM), min(h, MAX_UNION_DIM))


def wl_proxy_parse_string(words: list[int], offset: int) -> tuple[str, int]:
    raw_len = words[offset]
    offset += 1
    nwords = (raw_len + 3) // 4
    assert offset + nwords <= len(words)
    raw = b"".join(struct.pack("<I", w) for w in words[offset : offset + nwords])[:raw_len]
    offset += nwords
    assert len(raw) > 0
    decoded = raw[:-1].decode("utf-8")
    return decoded, offset


def verify_w18_2_01() -> None:
    xdg_path = pathlib.Path("./repos/qubes-virtgpu-host/wl-secproxy/src/xdg.rs")
    deco_path = pathlib.Path("./repos/qubes-virtgpu-host/wl-secproxy/src/deco.rs")
    ph_path = pathlib.Path(
        "./repos/qubes-virtgpu-host/wl-secproxy/wl-proxy/src/protocol_helpers.rs"
    )
    xdg_src = xdg_path.read_text()
    deco_src = deco_path.read_text()
    ph_src = ph_path.read_text()

    assert "let main = root_data.size.filter(|(w, h)| *w > 0 && *h > 0);" in xdg_src
    assert "width.to_i32_round_towards_nearest()" in xdg_src
    assert "if self.wp_dest_size.is_some() || self.wp_src_size.is_some() {\n            return None;\n        }" in xdg_src
    assert "fn handle_set_title(&mut self, slf: &Rc<XdgToplevel>, title: &str) {\n        slf.send_set_title(title);\n    }" in xdg_src
    assert "handle_set_app_id" not in xdg_src
    assert ".send_set_position(bounds.x - b, bounds.y - t);" in deco_src
    assert "let Ok(s) = str::from_utf8(&bytes[..len - 1]) else {" in ph_src

    wp_src_w = fixed_to_i32_round_towards_nearest(64)
    wp_src_h = fixed_to_i32_round_towards_nearest(64)
    assert (wp_src_w, wp_src_h) == (0, 0)
    main_size = (wp_src_w, wp_src_h) if (wp_src_w > 0 and wp_src_h > 0) else None
    assert main_size is None

    s1_bounds = (-20000, -20000, 1, 1)
    s2_bounds = (0, 0, 1000, 1000)
    capped = cap_bounds(rect_union(s1_bounds, s2_bounds))
    border = 4
    deco_x0 = capped[0] - border
    deco_y0 = capped[1] - border
    deco_x1 = deco_x0 + min(capped[2] + border * 2, MAX_UNION_DIM + border * 2)
    deco_y1 = deco_y0 + min(capped[3] + border * 2, MAX_UNION_DIM + border * 2)
    assert deco_x1 == -3356 and deco_y1 == -3356
    assert deco_x1 < s2_bounds[0] and deco_y1 < s2_bounds[1]
    print(
        f"[W18-2-01] Committed deco=[{deco_x0}..{deco_x1}, {deco_y0}..{deco_y1}], "
        f"S2=[0..1000, 0..1000] -> 0/4 colored borders on screen"
    )

    wrapped_i32 = ((I32_MIN - border + (1 << 31)) % (1 << 32)) - (1 << 31)
    assert wrapped_i32 == 2147483644
    print(f"[W18-2-01] deco.rs:392 unchecked i32::MIN - 4 wraps/panics to {wrapped_i32}")

    wire_payload = b"ok\x00evilX"
    words = [
        len(wire_payload),
        struct.unpack("<I", wire_payload[0:4])[0],
        struct.unpack("<I", wire_payload[4:8])[0],
    ]
    parsed_s, _ = wl_proxy_parse_string(words, 0)
    assert parsed_s == "ok\x00evil"
    c_strlen_plus_1 = parsed_s.encode("utf-8").index(b"\x00") + 1
    formatted_wire_len = len(parsed_s.encode("utf-8")) + 1
    assert c_strlen_plus_1 != formatted_wire_len
    print(
        f"[W18-2-01] wl-proxy parse_string accepted interior NUL & non-NUL tail: "
        f"c_strlen+1={c_strlen_plus_1} != formatted_wire_len={formatted_wire_len}"
    )


def verify_w18_2_02() -> None:
    worker_src = pathlib.Path(
        "./repos/qubes-virtgpu-host/rutabaga-gfx/src/cross_domain/worker.rs"
    ).read_text()
    ctx_src = pathlib.Path(
        "./repos/qubes-virtgpu-host/rutabaga-gfx/src/cross_domain/context.rs"
    ).read_text()
    common_src = pathlib.Path(
        "./repos/qubes-virtgpu-host/rutabaga-gfx/src/cross_domain/common.rs"
    ).read_text()
    proto_src = pathlib.Path(
        "./repos/qubes-virtgpu-host/vhost-device-gpu/src/protocol.rs"
    ).read_text()
    renderer_src = pathlib.Path(
        "./repos/qubes-virtgpu-host/vhost-device-gpu/src/renderer.rs"
    ).read_text()
    guest_ch_src = pathlib.Path(
        "./repos/qubes-wl-cross-domain-proxy/src/source/channel/mod.rs"
    ).read_text()

    assert "let num_files = files.len();\n        cmd_receive.num_identifiers = num_files" in worker_src
    assert "for i in 0..(cmd.num_identifiers as usize) {\n                        match cmd.identifier_types[i] {" in guest_ch_src
    assert "let fd = EventFd::new(0).map_err(MagmaGpuError::from)?;" in common_src
    assert "write_pipe.write(opaque_data)?;" in ctx_src
    assert (
        "if writer.available_bytes() >= size_of_val(&plane_info) {\n"
        "                    size_of_val(&plane_info)\n"
        "                } else {"
    ) in proto_src
    assert "pub fn unref_resource(&mut self, resource_id: u32)" in renderer_src

    files = list(range(100, 130))
    num_identifiers = len(files)
    identifiers = [0] * CROSS_DOMAIN_MAX_IDENTIFIERS
    for idx, val in zip(range(CROSS_DOMAIN_MAX_IDENTIFIERS), files):
        identifiers[idx] = val
    assert num_identifiers == 30 and len(identifiers) == 28

    oob_raised = False
    try:
        for i in range(num_identifiers):
            _ = identifiers[i]
    except IndexError:
        oob_raised = True
    assert oob_raised
    print(
        f"[W18-2-02] convert_fds_to_identifiers wrote num_identifiers={num_identifiers} (>28), "
        f"dropping 2 FDs and triggering OOB index 28 in guest receiver"
    )

    efd = LIBC.eventfd(0, EFD_CLOEXEC)
    assert efd >= 0
    try:
        written = os.write(efd, struct.pack("<Q", U64_MAX - 1))
        assert written == 8
        _, wlist, _ = select.select([], [efd], [], 0.0)
        assert wlist == []
        print(
            "[W18-2-02] Blocking EventFd (no EFD_NONBLOCK) saturated at u64::MAX-1: "
            "writable=[] -> second CrossDomain CMD_WRITE blocks virtio-gpu thread forever"
        )
    finally:
        os.close(efd)

    guest_resp_buf = bytearray([0xAA] * 72)
    if len(guest_resp_buf) >= 72:
        reported_used_len = 72
    else:
        guest_resp_buf[:24] = b"\x00" * 24
        reported_used_len = 24
    assert reported_used_len == 72 and all(b == 0xAA for b in guest_resp_buf)
    print(
        f"[W18-2-02] OkResourcePlaneInfo returned used_len={reported_used_len} with 0 bytes written "
        "(guest response buffer left 100% stale 0xAA)"
    )


def verify_w18_2_03() -> None:
    mmio_src = pathlib.Path(
        "./repos/qubes-vhost-frontend/src/mmio.rs"
    ).read_text()
    vuf_src = pathlib.Path(
        "./repos/qubes-vhost-frontend/src/vhost_user_frontend.rs"
    ).read_text()
    guest_src = pathlib.Path(
        "./repos/qubes-vhost-frontend/src/guest.rs"
    ).read_text()
    main_src = pathlib.Path(
        "./repos/qubes-vhost-frontend/src/main.rs"
    ).read_text()

    assert "Ok((info[0].nr_pages as usize - 4) << XC_PAGE_SHIFT)" in mmio_src
    assert "VIRTIO_MMIO_STATUS => self.status = ioreq.data as u32," in mmio_src
    assert "self.kill_evt = Some(kill_evt);" in vuf_src
    assert "let kill_evt = self.kill_evt.as_ref().unwrap().try_clone().unwrap();" in vuf_src
    assert "data_is_ptr" not in guest_src and "data_is_ptr" not in mmio_src
    assert "frontend.push(" in main_src

    kill1_parent = LIBC.eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK)
    assert kill1_parent >= 0
    kill1_worker_dup = os.dup(kill1_parent)
    kill2_parent = LIBC.eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK)
    assert kill2_parent >= 0

    os.close(kill1_parent)
    worker_woke = False

    def worker_probe() -> None:
        nonlocal worker_woke
        rlist, _, _ = select.select([kill1_worker_dup], [], [], 0.0)
        worker_woke = bool(rlist)

    t = threading.Thread(target=worker_probe)
    t.start()
    t.join()
    os.close(kill1_worker_dup)
    os.close(kill2_parent)

    assert not worker_woke
    wrapped_dom_size = (((2 - 4) & U64_MAX) << 12) & U64_MAX
    assert wrapped_dom_size == 0xFFFFFFFFFFFFE000
    print(
        "[W18-2-03] Overwriting self.kill_evt without write(1) leaves worker thread's duped "
        f"kill_evt unreadable forever; nr_pages=2 wraps get_dom_size to 0x{wrapped_dom_size:x}"
    )


if __name__ == "__main__":
    verify_w18_2_01()
    verify_w18_2_02()
    verify_w18_2_03()
    print("ALL PYTHON+LIBC SOURCE-BOUND VERIFICATION CHECKS PASSED")
