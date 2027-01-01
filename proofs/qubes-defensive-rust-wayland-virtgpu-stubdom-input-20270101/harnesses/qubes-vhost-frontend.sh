#!/bin/bash
# Checks for qubes-vhost-frontend. Argument: a clone of the repository.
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

## The guest thread (src/guest.rs) waits on one epoll set for the eventfd of
## every device. The device's backend thread holds a duplicate of that
## eventfd, so closing the device's own descriptor leaves the epoll entry in
## place. XenEpoll::del() is what the patch adds. Without it, the fallback
## below does nothing, which is all that the unpatched guest code does when a
## device is removed.
cat >> "${scratch}/src/epoll.rs" <<'RUST'

#[cfg(test)]
mod harness {
    use std::os::fd::AsRawFd;

    use vmm_sys_util::eventfd::{EFD_NONBLOCK, EventFd};

    use super::*;

    #[allow(dead_code)]
    trait DelFallback {
        fn del(&self, _fd: i32) -> Result<()> {
            Ok(())
        }
    }
    impl DelFallback for XenEpoll {}

    // add_device(), the backend thread writing after remove_device()
    #[test]
    fn fix_removed_device_does_not_wake_the_guest_thread() {
        let dead_evt = EventFd::new(EFD_NONBLOCK).unwrap();
        let backend_copy = dead_evt.try_clone().unwrap();
        let epoll = XenEpoll::new(vec![]).unwrap();
        epoll.add(dead_evt.as_raw_fd()).unwrap();

        epoll.del(dead_evt.as_raw_fd()).unwrap();
        drop(dead_evt);
        backend_copy.write(1).unwrap();

        // nobody reads the eventfd any more, so a stale entry is ready for good
        assert!(!epoll.wait_timeout(0).unwrap());
        assert!(!epoll.wait_timeout(0).unwrap());
    }

    #[test]
    fn keep_live_device_wakes_the_guest_thread() {
        let dead_evt = EventFd::new(EFD_NONBLOCK).unwrap();
        let backend_copy = dead_evt.try_clone().unwrap();
        let epoll = XenEpoll::new(vec![]).unwrap();
        epoll.add(dead_evt.as_raw_fd()).unwrap();

        assert!(!epoll.wait_timeout(0).unwrap());
        backend_copy.write(1).unwrap();
        assert_eq!(epoll.wait().unwrap(), dead_evt.as_raw_fd());
        dead_evt.read().unwrap();
        assert!(!epoll.wait_timeout(0).unwrap());
    }

    #[test]
    fn fix_one_removed_device_leaves_the_others_watched() {
        let gone = EventFd::new(EFD_NONBLOCK).unwrap();
        let live = EventFd::new(EFD_NONBLOCK).unwrap();
        let epoll = XenEpoll::new(vec![gone.as_raw_fd(), live.as_raw_fd()]).unwrap();

        epoll.del(gone.as_raw_fd()).unwrap();
        gone.write(1).unwrap();
        assert!(!epoll.wait_timeout(0).unwrap());
        live.write(1).unwrap();
        assert_eq!(epoll.wait().unwrap(), live.as_raw_fd());
    }
}
RUST

## the whole daemon, with the patched call sites in guest.rs, must build
(cd -- "${scratch}" && cargo build --color never >"${scratch}/build.log" 2>&1) || {
   cat -- "${scratch}/build.log" >&2
   abort_setup "qubes-vhost-frontend does not build"
}

cargo_test_cases "${scratch}" harness::

finish
