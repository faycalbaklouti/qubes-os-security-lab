<!-- source: https://github.com/rust-vmm/rust-vmm/issues/238 -->
The `VhostUserInflight` struct implements `ByteValued`, but it has 4 bytes of padding at the end, so reading that uninitialized memory is UB, making the API unsound

/// Single memory region descriptor as payload for ADD\_MEM\_REG and REM\_MEM\_REG
/// requests.
#\[repr(C)\]
#\[derive(Copy, Clone, Default)\]
pub struct VhostUserInflight {
/// Size of the area to track inflight I/O.
pub mmap\_size: u64,
/// Offset of this area from the start of the supplied file descriptor.
pub mmap\_offset: u64,
/// Number of virtqueues.
pub num\_queues: u16,
/// Size of virtqueues.
pub queue\_size: u16,
}
...
unsafe impl ByteValued for VhostUserInflight {}

the problem is basically reading that uninitialized memory as `&[u8]`, since type reading uinit memory is UB and a reference to uninit mem is also UB.

## Possible solution

Although the right thing to do is to fix qemu and have this struct be packed, it will be difficult not to break backward compatibility.

Perhaps, we can fix this while keeping the backwards compatibility:
Make `VhostUserInflight` `#[repr(C, packed)]`, after reading `VhostUserInflight`, read `MaybeUninit<u32>`, we can add a new method `Endpoint<R>::skip(len: usize)`. But, we need to skip it at the beginning of `BackendReqHandler::handle_request()`

pub fn handle\_request(&mut self) -\> Result<()\> {
let (size, buf) = match hdr.get\_size() {
0 =\> (0, vec!\[0u8; 0\]),
len =\> {
let (size2, rbuf) = self.main\_sock.recv\_data(len as usize)?; // the UB happens inside recv\_data()
if size2 != len as usize {
return Err(Error::InvalidMessage);
}
(size2, rbuf)
}
};

Fix qemu (and frontend) adding an explicit padding field guaranteeing that it will be initialized to `0`:

typedef struct VhostUserInflight {
uint64\_t mmap\_size;
uint64\_t mmap\_offset;
uint16\_t num\_queues;
uint16\_t queue\_size;
uint32\_t padding; // MUST be zero initialized
} VhostUserInflight;

but this forces us to have two `VhostUserInflight` definitions, one for the backend and one for the frontend, because the frontend must continue sending the unpacked version with padding.

This issue is to continue the discussion started on [rust-vmm/vhost#208](https://github.com/rust-vmm/vhost/pull/208)
