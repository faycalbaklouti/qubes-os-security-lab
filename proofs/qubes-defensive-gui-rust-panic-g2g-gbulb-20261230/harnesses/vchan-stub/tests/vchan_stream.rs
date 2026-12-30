// Checks of vchan::Vchan against the libvchan stand-in of this directory:
// transfers larger than the ring or than INT_MAX, which use the existing API only.
use std::io::Read;
use std::os::raw::c_int;
use vchan::Vchan;

struct Shared<'a>(&'a Vchan);
// SAFETY: the stand-in of libvchan locks every call
unsafe impl Send for Shared<'_> {}

impl Shared<'_> {
    fn send(&self, data: &[u8]) -> Result<(), vchan::Error> {
        self.0.send(data)
    }
}

fn pattern(len: usize) -> Vec<u8> {
    (0..len).map(|i| (i * 7 + 3) as u8).collect()
}

#[test]
fn send_and_recv_data_larger_than_the_ring() {
    let vchan = Vchan::server(1u16, 6000, 16, 16).unwrap();
    let data = pattern(1000);
    let mut received = vec![0; data.len()];
    let (sent, recv) = std::thread::scope(|s| {
        let shared = Shared(&vchan);
        let data = &data;
        let sender = s.spawn(move || shared.send(data));
        let recv = vchan.recv(&mut received);
        (sender.join().unwrap(), recv)
    });
    sent.expect("send of 1000 bytes through a ring of 16");
    recv.expect("recv of 1000 bytes through a ring of 16");
    assert_eq!(received, data);
}

#[test]
fn recv_into_a_vec_larger_than_the_ring() {
    let vchan = Vchan::server(1u16, 6000, 16, 16).unwrap();
    let data = pattern(100);
    let mut received = vec![1, 2, 3];
    let (sent, recv) = std::thread::scope(|s| {
        let shared = Shared(&vchan);
        let data = &data;
        let sender = s.spawn(move || shared.send(data));
        let recv = vchan.recv_into(&mut received, data.len());
        (sender.join().unwrap(), recv)
    });
    sent.unwrap();
    recv.expect("recv_into of 100 bytes through a ring of 16");
    assert_eq!(&received[..3], [1, 2, 3]);
    assert_eq!(&received[3..], data);
}

#[test]
fn read_into_a_buffer_larger_than_c_int_max() {
    let mut vchan = Vchan::server(1u16, 6000, 16, 16).unwrap();
    vchan.send(b"hello").unwrap();
    // zeroed memory that the process never touches
    let mut buffer = vec![0u8; c_int::MAX as usize + 2];
    let n = vchan.read(&mut buffer).expect("read of more than INT_MAX bytes");
    assert_eq!(&buffer[..n], b"hello");
}
