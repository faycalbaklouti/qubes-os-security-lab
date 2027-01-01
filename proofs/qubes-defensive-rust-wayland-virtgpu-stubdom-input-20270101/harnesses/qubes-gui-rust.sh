#!/bin/bash
# Checks for qubes-gui-rust. Argument: a clone of the repository.
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "${here}/lib.sh"
# shellcheck source=cargo_cases.sh
. "${here}/cargo_cases.sh"

clone="$(cd -- "${1:?usage: $0 CLONE}" && pwd)"
need_cargo
scratch="$(mktemp -d)"
trap 'rm -rf -- "${scratch}"' EXIT
git -C "${clone}" archive HEAD | tar -x -m -C "${scratch}"
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-${scratch}/target}"

## The test binaries link against libvchan-xen, which only exists in a Xen
## environment. The tests use a mock vchan, so a library with the same symbols
## that does nothing is enough.
stub="${scratch}/stub"
mkdir "${stub}"
compile_or_abort "libvchan-xen stand-in" \
   gcc -Wall -Wextra -Werror -shared -fPIC -o "${stub}/libvchan-xen.so" \
   "${here}/qubes-gui-rust/libvchan-xen-stub.c"
export RUSTFLAGS="-C link-arg=-L${stub} -C link-arg=-Wl,-rpath,${stub}"

## Connection::send_raw() with a message that cannot be sent. The vchan is
## absent: a correct send_raw() refuses the message before it gets that far.
cat >> "${scratch}/qubes-gui-connection/src/tests.rs" <<'RUST'

#[test]
fn fix_send_raw_returns_an_error_for_a_message_that_cannot_be_sent() {
    let mut under_test = Connection {
        raw: RawMessageStream::<Option<Vchan>> {
            vchan: None,
            queue: Default::default(),
            state: ReadState::ReadingHeader,
            buffer: vec![],
            did_reconnect: false,
            xconf: Default::default(),
            kind: Kind::Agent,
            domid: 0,
        },
    };
    let window = qubes_gui::WindowID::from(1u32);
    let clipboard = qubes_gui::Msg::ClipboardData as u32;
    let too_large = vec![0u8; qubes_gui::MAX_CLIPBOARD_SIZE as usize + 1];
    let cases: [(&[u8], u32); 3] = [
        (&too_large, clipboard),
        (&[0u8; 4], qubes_gui::Msg::Execute as u32),
        (&[], u32::MAX),
    ];
    for (message, ty) in cases {
        let result = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
            under_test.send_raw(message, window, ty)
        }));
        let e = result.expect("send_raw() panicked").unwrap_err();
        assert_eq!(e.kind(), ErrorKind::InvalidInput);
    }
}

#[test]
fn keep_send_raw_passes_a_valid_message_to_the_vchan() {
    // a valid message is not rejected by the validation: it gets to the
    // vchan, which is absent, so this fails there and not with InvalidInput
    let mut under_test = Connection {
        raw: RawMessageStream::<Option<Vchan>> {
            vchan: None,
            queue: Default::default(),
            state: ReadState::ReadingHeader,
            buffer: vec![],
            did_reconnect: false,
            xconf: Default::default(),
            kind: Kind::Agent,
            domid: 0,
        },
    };
    let window = qubes_gui::WindowID::from(1u32);
    let clipboard = qubes_gui::Msg::ClipboardData as u32;
    let caught = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        under_test.send_raw(&[0u8; 8], window, clipboard)
    }));
    assert!(caught.is_err(), "the valid message must reach the vchan");
}
RUST

cargo_test_cases "${scratch}" "" -p qubes-gui-connection -p qubes-gui

## Message for DumpAck: a program that needs it must build. A program that
## needs the same for a message that has always had the impl shows that the
## setup itself works.
probe="$(mktemp -d)"
trap 'rm -rf -- "${scratch}" "${probe}"' EXIT
mkdir -p "${probe}/src/bin"
cat > "${probe}/Cargo.toml" <<TOML
[package]
name = "probe"
version = "0.0.0"
edition = "2018"

[dependencies]
qubes-gui = { path = "${scratch}/qubes-gui" }

[workspace]
TOML
cat > "${probe}/src/bin/control.rs" <<'RUST'
fn needs_message<T: qubes_gui::Message>() {}
fn main() {
    needs_message::<qubes_gui::Keypress>();
}
RUST
cat > "${probe}/src/bin/dump_ack.rs" <<'RUST'
fn needs_message<T: qubes_gui::Message>() {}
fn main() {
    needs_message::<qubes_gui::DumpAck>();
}
RUST
(cd -- "${probe}" && cargo build --color never --bin control >"${probe}/control.log" 2>&1) || {
   cat -- "${probe}/control.log" >&2
   abort_setup "the probe for Message does not build"
}
rc=0
(cd -- "${probe}" && cargo build --color never --bin dump_ack >"${probe}/dump_ack.log" 2>&1) || rc=$?
case_result fix-dump-ack-implements-message "${rc}"

finish
