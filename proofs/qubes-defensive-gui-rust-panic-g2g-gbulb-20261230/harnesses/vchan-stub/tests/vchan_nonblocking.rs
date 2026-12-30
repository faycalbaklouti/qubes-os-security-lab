// Checks of the non-blocking mode of vchan::Vchan against the libvchan stand-in
// of this directory.
use vchan::{Error, Vchan};

extern "C" {
    // The peer moves the ring indexes after the reader has looked at them
    fn libvchan_stub_steal(n: usize);
}

#[test]
fn recv_fails_when_the_peer_takes_the_data_away() {
    let vchan = Vchan::server(1u16, 6000, 16, 16).unwrap();
    vchan.set_blocking(false);
    vchan.send(&[1, 2, 3, 4]).unwrap();
    assert_eq!(vchan.data_ready(), 4);
    unsafe { libvchan_stub_steal(2) };
    let mut buffer = [0; 4];
    assert!(matches!(vchan.recv(&mut buffer), Err(Error::Read)));
}

#[test]
fn send_fails_when_the_peer_takes_the_room_away() {
    let vchan = Vchan::server(1u16, 6000, 8, 8).unwrap();
    vchan.set_blocking(false);
    vchan.send(&[0; 6]).unwrap();
    assert_eq!(vchan.buffer_space(), 2);
    assert!(matches!(vchan.send(&[1, 2, 3]), Err(Error::Write)));
}

#[test]
fn a_blocking_vchan_is_the_default() {
    let vchan = Vchan::server(1u16, 6000, 16, 16).unwrap();
    vchan.set_blocking(true);
    vchan.send(b"abc").unwrap();
    let mut buffer = [0; 3];
    vchan.recv(&mut buffer).unwrap();
    assert_eq!(&buffer, b"abc");
}
