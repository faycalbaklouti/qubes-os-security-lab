use std::{
    io::Read,
    os::unix::net::{UnixListener, UnixStream},
    sync::mpsc,
    thread,
    time::{Duration, Instant},
};

use qubes_virtgpu_host::{renderer::Renderer, GpuConfigBuilder};
use vhost::vhost_user::Backend;
use vhost_user_backend::{VringRwLock, VringT};
use vm_memory::{GuestAddress, GuestMemoryAtomic, GuestMemoryMmap};

const CAPSET_CROSS_DOMAIN: u32 = 5;
const BLOB_MEM_GUEST: u32 = 1;
const BLOB_FLAG_USE_MAPPABLE: u32 = 1;
const DRM_FORMAT_ARGB8888: u32 = 0x3432_5241;
const WATCHDOG: Duration = Duration::from_secs(4);

fn cmd(kind: u8, size: u16, body: &[u32]) -> Vec<u8> {
    let s = size.to_le_bytes();
    let mut v = vec![kind, 0, s[0], s[1], 0, 0, 0, 0];
    for w in body {
        v.extend_from_slice(&w.to_le_bytes());
    }
    v
}

fn cpu_seconds() -> f64 {
    let mut ru: libc::rusage = unsafe { std::mem::zeroed() };
    unsafe { libc::getrusage(libc::RUSAGE_SELF, &mut ru) };
    (ru.ru_utime.tv_sec + ru.ru_stime.tv_sec) as f64
        + (ru.ru_utime.tv_usec + ru.ru_stime.tv_usec) as f64 / 1e6
}

fn rss_kib() -> u64 {
    std::fs::read_to_string("/proc/self/status")
        .unwrap()
        .lines()
        .find(|l| l.starts_with("VmRSS:"))
        .and_then(|l| l.split_whitespace().nth(1))
        .and_then(|v| v.parse().ok())
        .unwrap_or(0)
}

fn thread_count() -> usize {
    std::fs::read_dir("/proc/self/task").map(|d| d.count()).unwrap_or(0)
}

fn start_fake_compositor() {
    let dir = format!("/tmp/exp-u35-verifier-wl-{}", std::process::id());
    std::fs::create_dir_all(&dir).unwrap();
    std::env::set_var("XDG_RUNTIME_DIR", &dir);
    std::env::set_var("WAYLAND_DISPLAY", "wayland-0");
    let listener = UnixListener::bind(format!("{dir}/wayland-0")).unwrap();
    thread::spawn(move || {
        for conn in listener.incoming() {
            let Ok(mut conn) = conn else { continue };
            thread::spawn(move || {
                let mut sink = [0u8; 4096];
                while matches!(conn.read(&mut sink), Ok(n) if n > 0) {}
            });
        }
    });
}

fn setup_with_init(ring_entries: Vec<(GuestAddress, usize)>, init_body: [u32; 3]) -> Renderer {
    let mem = GuestMemoryMmap::<()>::from_ranges(&[(GuestAddress(0), 1 << 20)]).unwrap();
    let vring = VringRwLock::new(GuestMemoryAtomic::new(mem.clone()), 256).unwrap();
    let (sock, peer) = UnixStream::pair().unwrap();
    std::mem::forget(peer);
    let config = GpuConfigBuilder::default().build().unwrap();
    let mut r = Renderer::new(&vring, &config, Backend::from_stream(sock));
    r.create_context(1, CAPSET_CROSS_DOMAIN, Some("exp-u35-verifier")).unwrap();
    r.resource_create_blob(0, 1, 0, 4096, BLOB_MEM_GUEST, BLOB_FLAG_USE_MAPPABLE, ring_entries, &mem)
        .unwrap();
    r.context_attach_resource(1, 1).unwrap();
    let mut init = cmd(1, 36, &init_body);
    init.resize(36, 0);
    r.submit_command(1, &mut init, &[]).unwrap();
    r
}

fn watchdog(label: &'static str) -> mpsc::Sender<()> {
    let (tx, rx) = mpsc::channel::<()>();
    let cpu0 = cpu_seconds();
    let rss0 = rss_kib();
    thread::spawn(move || {
        if rx.recv_timeout(WATCHDOG).is_err() {
            println!(
                "RESULT {label}: HANG after {}s; CPU +{:.2}s; RSS {} KiB -> {} KiB",
                WATCHDOG.as_secs(),
                cpu_seconds() - cpu0,
                rss0,
                rss_kib()
            );
            std::process::exit(0);
        }
    });
    tx
}

fn run_bounded(mut r: Renderer, mut stream: Vec<u8>, label: &'static str) {
    let t0 = Instant::now();
    let done = watchdog(label);
    let res = r.submit_command(1, &mut stream, &[]);
    let _ = done.send(());
    println!(
        "RESULT {label}: returned in {:.3}s: {:?}",
        t0.elapsed().as_secs_f64(),
        res.map(|_| ()).map_err(|e| format!("{e:?}"))
    );
}

fn run_reinit(second_chan_type: u32, label: &'static str) {
    start_fake_compositor();
    let t_before = thread_count();
    let mut r = setup_with_init(vec![(GuestAddress(0x1000), 4096)], [1, 1, 1]);
    let t_after_init1 = thread_count();
    let mut init2 = cmd(1, 36, &[1, 1, second_chan_type]);
    init2.resize(36, 0);
    let second = r.submit_command(1, &mut init2, &[]);
    let t_after_init2 = thread_count();
    let t0 = Instant::now();
    let done = watchdog(label);
    let res = r.destroy_context(1);
    let _ = done.send(());
    thread::sleep(Duration::from_millis(50));
    let t_after_destroy = thread_count();
    println!(
        "RESULT {label}: second_init={:?} destroy_in={:.3}s destroy={:?} threads=({t_before}->{t_after_init1}->{t_after_init2}->{t_after_destroy})",
        second.map(|_| ()).map_err(|e| format!("{e:?}")),
        t0.elapsed().as_secs_f64(),
        res.map(|_| ()).map_err(|e| format!("{e:?}"))
    );
}

fn main() {
    let mode = std::env::args().nth(1).unwrap_or_default();
    let ring = vec![(GuestAddress(0x1000), 4096)];
    match mode.as_str() {
        "control" => run_bounded(
            setup_with_init(ring, [1, 0, 0]),
            cmd(2, 24, &[64, 64, DRM_FORMAT_ARGB8888, 0]),
            "control",
        ),
        "f02-poll0" => run_bounded(
            setup_with_init(ring, [1, 0, 0]),
            cmd(3, 0, &[]),
            "f02-poll0",
        ),
        "f02-reqs0" => run_bounded(
            setup_with_init(ring, [1, 0, 0]),
            cmd(2, 0, &[64, 64, DRM_FORMAT_ARGB8888, 0]),
            "f02-reqs0",
        ),
        "f03-emptyring" => run_bounded(
            setup_with_init(Vec::new(), [1, 0, 0]),
            cmd(2, 24, &[64, 64, DRM_FORMAT_ARGB8888, 0]),
            "f03-emptyring",
        ),
        "f04-chan1-then-chan0" => run_reinit(0, "f04-chan1-then-chan0"),
        "f04-chan1-then-chan1" => run_reinit(1, "f04-chan1-then-chan1"),
        _ => std::process::exit(2),
    }
}
