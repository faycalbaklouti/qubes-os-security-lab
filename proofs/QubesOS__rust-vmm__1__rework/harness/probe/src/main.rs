// Maps grant pages a guest exported with /dev/xen/gntalloc through vm-memory's lazy Xen grant
// mapping (MmapXenFlags::GRANT | NO_ADVANCE_MAP) and runs one access per invocation.
// usage: probe <case> <domid> <first-gref> <count>
use std::fs::OpenOptions;
use std::sync::atomic::{AtomicU32, Ordering};
use vm_memory::{
    Bytes, FileOffset, GuestAddress, GuestMemoryRegion, GuestRegionMmap, MemoryRegionAddress,
    MmapRange, MmapRegion, MmapXenFlags, VolatileMemory, VolatileSlice,
};

const PAGE: usize = 4096;

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let case = args[1].as_str();
    let domid: u32 = args[2].parse().unwrap();
    let gref: u64 = args[3].parse().unwrap();
    let count: usize = args[4].parse().unwrap();

    let gntdev = OpenOptions::new()
        .read(true)
        .write(true)
        .open("/dev/xen/gntdev")
        .unwrap();
    let addr = GuestAddress((1 << 63) | (gref * PAGE as u64));
    let range = MmapRange::new(
        count * PAGE,
        Some(FileOffset::new(gntdev, 0)),
        addr,
        MmapXenFlags::GRANT.bits() | MmapXenFlags::NO_ADVANCE_MAP.bits(),
        domid,
    );
    let region: GuestRegionMmap =
        GuestRegionMmap::new(MmapRegion::from_range(range).unwrap(), addr).unwrap();
    let mem = region.as_volatile_slice().unwrap();

    match case {
        "read_magic" => {
            let mut buf = [0u8; 32];
            region.read_slice(&mut buf, MemoryRegionAddress(0)).unwrap();
            println!("guest magic: {}", String::from_utf8_lossy(&buf).trim_end_matches('\0'));
        }
        "write_obj" => {
            for (i, off) in [0x80u64, 0xff8, 0x1ff8, 0x3000].iter().enumerate() {
                region.write_obj(0x1000_0000_0000_0000u64 + i as u64, MemoryRegionAddress(*off)).unwrap();
            }
            let v: Vec<u64> = [0x80u64, 0xff8, 0x1ff8, 0x3000]
                .iter()
                .map(|o| region.read_obj(MemoryRegionAddress(*o)).unwrap())
                .collect();
            println!("write_obj/read_obj across pages: {:x?}", v);
        }
        "host_address" => {
            println!("get_host_address(0x100) -> {:?}", region.get_host_address(MemoryRegionAddress(0x100)));
        }
        "atomic" => {
            region.store(0xfeed_beefu32, MemoryRegionAddress(0x200), Ordering::SeqCst).unwrap();
            let v: u32 = region.load(MemoryRegionAddress(0x200), Ordering::SeqCst).unwrap();
            println!("atomic store/load at 0x200 -> {:#x}", v);
        }
        "atomic_ref" => match mem.get_atomic_ref::<AtomicU32>(0x200) {
            Ok(r) => println!("get_atomic_ref -> Ok, load {:#x}", r.load(Ordering::SeqCst)),
            Err(e) => println!("get_atomic_ref -> Err({:?})", e),
        },
        "array_cross_page" => {
            let array = mem.get_array_ref::<u64>(0xff0, 4).unwrap();
            array.copy_from(&[0x1111_2222_3333_4444, 0x5555_6666_7777_8888, 0x9999_aaaa_bbbb_cccc, 0xdddd_eeee_ffff_0001]);
            let mut out = [0u64; 4];
            array.copy_to(&mut out);
            println!("u64 array at 0xff0 (crosses a page): {:x?}", out);
        }
        "copy_out" => {
            let mut buf = [0u8; 32];
            mem.get_slice(0, 32).unwrap().copy_to_volatile_slice(VolatileSlice::from(&mut buf[..]));
            println!("copy_to_volatile_slice into a local buffer: {}", String::from_utf8_lossy(&buf).trim_end_matches('\0'));
        }
        "overlap_copy" => {
            let len = 0x4000;
            let data: Vec<u8> = (0..len + 16).map(|i| (i % 251) as u8).collect();
            mem.write_slice(&data, 0).unwrap();
            mem.get_slice(0, len).unwrap().copy_to_volatile_slice(mem.get_slice(16, len).unwrap());
            let mut out = vec![0u8; len];
            mem.read_slice(&mut out, 16).unwrap();
            let bad = out.iter().zip(&data[..len]).filter(|(a, b)| a != b).count();
            println!("16 KiB copy shifted by +16 bytes within the region: mismatches={}/{}", bad, len);
        }
        "empty_page_aligned" => {
            let empty = mem.get_slice(0x1000, 0).unwrap();
            println!("empty slice at 0x1000: ptr_guard().len() -> {}", empty.ptr_guard().len());
        }
        _ => panic!("unknown case"),
    }
}
