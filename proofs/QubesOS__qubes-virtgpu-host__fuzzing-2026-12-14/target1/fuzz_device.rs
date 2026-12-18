// audit fuzz target: the device server's control-queue command loop.
//
// One input is a list of virtqueue requests. Each request is
//   u16 out_len, u16 in_len, out_len bytes
// and becomes one descriptor chain on the control queue of a fake guest:
// a device-readable buffer with the bytes, then (if in_len > 0) a
// device-writable reply buffer. The whole queue is handed to the server's real
// VhostUserBackend::handle_event(), so decoding (protocol.rs), dispatch and
// reply encoding (device.rs), the Renderer (renderer.rs) and rutabaga_gfx run
// exactly as they do for a guest. Nothing in the server is stubbed.
//
// Environment:
//   FUZZ_CAPSET=xd (default) | xd,drm   capsets the server is started with
//   FUZZ_WL=1                           serve a fake Wayland peer (see peer())
//
// The guest memory is one static 1 MiB region, so it outlives every Renderer
// (the harness must not create lifetime bugs of its own). A fresh thread per
// input gives a fresh Renderer, because the server keeps it in a thread-local.
#![no_main]

use std::{
    io::{Read, Write},
    os::{
        fd::{AsRawFd, FromRawFd, OwnedFd},
        unix::net::{UnixListener, UnixStream},
    },
    sync::{Arc, OnceLock},
};

use libfuzzer_sys::fuzz_target;
use qubes_virtgpu_host::{device::VhostUserGpuBackend, GpuCapset, GpuConfigBuilder};
use vhost::vhost_user::Backend;
use vhost_user_backend::{VhostUserBackend, VringRwLock, VringT};
use vm_memory::{Bytes, GuestAddress, GuestMemoryAtomic, GuestMemoryMmap};
use vmm_sys_util::epoll::EventSet;

const MEM_SIZE: usize = 1 << 20;
const QSIZE: u16 = 64;
const DESC: u64 = 0x0000;
const AVAIL: u64 = 0x1000;
const USED: u64 = 0x2000;
const DATA: u64 = 0x1_0000;
const MAX_CHAINS: usize = 30;
const VRING_DESC_F_NEXT: u16 = 1;
const VRING_DESC_F_WRITE: u16 = 2;

struct Global {
    mem: GuestMemoryMmap,
    backend_sock: UnixStream,
    capset: GpuCapset,
}

static GLOBAL: OnceLock<Global> = OnceLock::new();

/// A fake host compositor: for every connection, send one message that carries
/// a memfd and the write end of a pipe (the two kinds of descriptor a Wayland
/// compositor passes to clients), then discard whatever the server sends.
fn peer(listener: UnixListener) {
    for conn in listener.incoming() {
        let Ok(mut conn) = conn else { continue };
        std::thread::spawn(move || {
            // SAFETY: plain libc calls on descriptors owned by this thread.
            unsafe {
                let memfd = libc::memfd_create(c"exp-u35-keymap".as_ptr(), libc::MFD_CLOEXEC);
                libc::ftruncate(memfd, 8192);
                let mut p = [0i32; 2];
                libc::pipe2(p.as_mut_ptr(), libc::O_CLOEXEC);
                let payload = [0x41u8; 64];
                let mut iov = libc::iovec {
                    iov_base: payload.as_ptr() as *mut _,
                    iov_len: payload.len(),
                };
                let mut cbuf = [0u8; 64];
                let mut msg: libc::msghdr = std::mem::zeroed();
                msg.msg_iov = &mut iov;
                msg.msg_iovlen = 1;
                msg.msg_control = cbuf.as_mut_ptr().cast();
                msg.msg_controllen = libc::CMSG_SPACE(8) as usize;
                let cmsg = libc::CMSG_FIRSTHDR(&msg);
                (*cmsg).cmsg_level = libc::SOL_SOCKET;
                (*cmsg).cmsg_type = libc::SCM_RIGHTS;
                (*cmsg).cmsg_len = libc::CMSG_LEN(8) as usize;
                let fds = [memfd, p[1]];
                std::ptr::copy_nonoverlapping(fds.as_ptr().cast::<u8>(), libc::CMSG_DATA(cmsg), 8);
                libc::sendmsg(conn.as_raw_fd(), &msg, libc::MSG_NOSIGNAL);
                libc::close(memfd);
                libc::close(p[1]);
                let _pipe_read = OwnedFd::from_raw_fd(p[0]);
                let mut sink = [0u8; 4096];
                while matches!(conn.read(&mut sink), Ok(n) if n > 0) {}
            }
        });
    }
}

fn global() -> &'static Global {
    GLOBAL.get_or_init(|| {
        // SAFETY: called once before any other thread exists.
        unsafe { libc::signal(libc::SIGPIPE, libc::SIG_IGN) };
        let dir = format!("/tmp/exp-u35-fuzz-{}", std::process::id());
        std::fs::create_dir_all(&dir).unwrap();
        std::env::set_var("XDG_RUNTIME_DIR", &dir);
        std::env::set_var("WAYLAND_DISPLAY", "wayland-0");
        if std::env::var_os("FUZZ_WL").is_some() {
            let listener = UnixListener::bind(format!("{dir}/wayland-0")).unwrap();
            std::thread::spawn(move || peer(listener));
        }
        // The server's back channel to the front end (SHMEM_MAP/UNMAP): keep the
        // other end open and drained so a send never blocks.
        let (backend_sock, mut front) = UnixStream::pair().unwrap();
        std::thread::spawn(move || {
            let mut sink = [0u8; 4096];
            while matches!(front.read(&mut sink), Ok(n) if n > 0) {}
        });
        let capset = match std::env::var("FUZZ_CAPSET").as_deref() {
            Ok("xd,drm") => GpuCapset::CROSS_DOMAIN | GpuCapset::DRM,
            _ => GpuCapset::CROSS_DOMAIN,
        };
        Global {
            mem: GuestMemoryMmap::<()>::from_ranges(&[(GuestAddress(0), MEM_SIZE)]).unwrap(),
            backend_sock,
            capset,
        }
    })
}

fn put_desc(mem: &GuestMemoryMmap, idx: u16, addr: u64, len: u32, flags: u16, next: u16) {
    let base = GuestAddress(DESC + u64::from(idx) * 16);
    let mut d = [0u8; 16];
    d[0..8].copy_from_slice(&addr.to_le_bytes());
    d[8..12].copy_from_slice(&len.to_le_bytes());
    d[12..14].copy_from_slice(&flags.to_le_bytes());
    d[14..16].copy_from_slice(&next.to_le_bytes());
    mem.write_slice(&d, base).unwrap();
}

fn load_queue(mem: &GuestMemoryMmap, data: &[u8]) {
    // Clear the ring area and the reply/ring pages a previous input may have used.
    mem.write_slice(&vec![0u8; MEM_SIZE], GuestAddress(0)).unwrap();
    let mut off = 0usize;
    let mut n = 0u16;
    let mut dptr = DATA;
    while (n as usize) < MAX_CHAINS && off + 4 <= data.len() {
        let out_len = u16::from_le_bytes([data[off], data[off + 1]]) as usize;
        let in_len = (u16::from_le_bytes([data[off + 2], data[off + 3]]) & 0x1fff) as u32;
        off += 4;
        let out_len = out_len.min(data.len() - off);
        mem.write_slice(&data[off..off + out_len], GuestAddress(dptr)).unwrap();
        let has_in = in_len > 0;
        put_desc(
            mem,
            n * 2,
            dptr,
            out_len as u32,
            if has_in { VRING_DESC_F_NEXT } else { 0 },
            n * 2 + 1,
        );
        dptr += (out_len as u64 + 15) & !15;
        if has_in {
            put_desc(mem, n * 2 + 1, dptr, in_len, VRING_DESC_F_WRITE, 0);
            dptr += (u64::from(in_len) + 15) & !15;
        }
        mem.write_slice(&(n * 2).to_le_bytes(), GuestAddress(AVAIL + 4 + u64::from(n) * 2))
            .unwrap();
        off += out_len;
        n += 1;
    }
    mem.write_slice(&n.to_le_bytes(), GuestAddress(AVAIL + 2)).unwrap();
}

fn new_vring(mem: &GuestMemoryMmap) -> VringRwLock {
    let vring = VringRwLock::new(GuestMemoryAtomic::new(mem.clone()), QSIZE).unwrap();
    vring.set_queue_size(QSIZE);
    vring.set_queue_info(DESC, AVAIL, USED).unwrap();
    vring.set_queue_ready(true);
    vring.set_enabled(true);
    vring
}

fn run(data: &[u8]) {
    let g = global();
    load_queue(&g.mem, data);
    let config = GpuConfigBuilder::default().set_capset(g.capset).build().unwrap();
    let backend: Arc<VhostUserGpuBackend> = VhostUserGpuBackend::new(config).unwrap();
    backend.update_memory(GuestMemoryAtomic::new(g.mem.clone())).unwrap();
    backend.set_backend_req_fd(Backend::from_stream(g.backend_sock.try_clone().unwrap()));
    let vrings = [new_vring(&g.mem), new_vring(&g.mem)];
    // Errors are what a guest sees as a dead queue; they are counted, not crashes.
    let _ = backend.handle_event(0, EventSet::IN, &vrings, 0);
    let _ = std::io::stderr().flush();
}

fuzz_target!(|data: &[u8]| {
    global();
    let data = data.to_vec();
    // A fresh thread per input: the server keeps its Renderer in a thread-local,
    // and dropping it at thread exit joins rutabaga's worker threads.
    let _ = std::thread::Builder::new()
        .name("vring-worker".into())
        .spawn(move || run(&data))
        .unwrap()
        .join();
});
