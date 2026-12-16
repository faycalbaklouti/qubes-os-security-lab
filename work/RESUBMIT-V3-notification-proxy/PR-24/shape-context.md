# Context for the shape review (base main b8c3dd9; branch tree 259f669e)

Round 1 asked to drop the invented error name and message; done. The caller now gets the conversion in Server::notify().

## Server::notify() tail (src/bin/notification-proxy-client.rs 205-220)
```rust
            .out
            .write_all(&*data)
            .await
            .expect("error writing to stdout");
        guard.out.flush().await.expect("Error writing to stdout");
        let (sender, receiver) = futures_channel::oneshot::channel();
        guard.map.insert(id, sender);
        drop(guard);
        eprintln!("Message sent to server");

        receiver
            .await
            .expect("sender crashed")
            .map_err(|(_a, b)| zbus::fdo::Error::Failed(b.unwrap_or("failed".to_owned())))
    }
}
```

## Client reply loop on the branch (src/bin/notification-proxy-client.rs 285-345)
```rust

            let options = bincode::DefaultOptions::new()
                .with_fixint_encoding()
                .with_native_endian()
                .reject_trailing_bytes();
            match options
                .deserialize(&bytes)
                .expect("malformed input from client")
            {
                ReplyMessage::Id { id, sequence } => server
                    .lock()
                    .await
                    .map
                    .remove(&sequence)
                    .expect("server violated the protocol")
                    .send(Ok(id))
                    .expect("task died"),
                ReplyMessage::DBusError {
                    name,
                    message,
                    sequence,
                } => server
                    .lock()
                    .await
                    .map
                    .remove(&sequence)
                    .expect("server violated the protocol")
                    .send(Err((name, message)))
                    .expect("task died"),
                ReplyMessage::Dismissed { id, reason } => {
                    let x = interface_ref.get().await;
                    x.notification_closed(interface_ref.signal_emitter(), id, reason)
                        .await
                        .expect("cannot emit signal");
                }
                ReplyMessage::ActionInvoked { id, action } => {
                    let x = interface_ref.get().await;
                    x.action_invoked(interface_ref.signal_emitter(), id, action)
                        .await
                        .expect("cannot emit signal");
                }
                ReplyMessage::ServerRestart => {
                    for (_key, value) in server.lock().await.map.drain() {
                        value
                            .send(Err(("Server died".to_string(), None)))
                            .expect("task died");
                    }
                    break 'outer;
                }
                ReplyMessage::UnknownError { sequence } => server
                    .lock()
                    .await
                    .map
                    .remove(&sequence)
                    .expect("server violated the protocol")
                    .send(Err((String::new(), None)))
                    .expect("task died"),
            }
        }
    }
}
```

## Server side that sends UnknownError (src/bin/notification-proxy-server.rs 155-175)
```rust
        tokio::task::spawn_local(async move {
            let out = emitter.send_notification(message.notification).await;
            let data = options
                .serialize(&match out {
                    Ok(id) => ReplyMessage::Id {
                        id: id.into(),
                        sequence,
                    },
                    Err(zbus::Error::MethodError(name, message, _)) => ReplyMessage::DBusError {
                        name: name.to_string(),
                        message,
                        sequence,
                    },
                    Err(e) => {
                        eprintln!("Serialization failed for {:?}", e);
                        ReplyMessage::UnknownError { sequence }
                    }
                })
                .expect("Serialization failed?");
            stdout.transmit(&*data).await
        });
```

Repository tests: cargo test passes on main and on the branch (fedora:41, cargo 1.91.1, qubes-utils-devel 4.3.17; 8 unit tests in src/lib.rs; the client binary has no test module). Tree: 259f669e78fe761f9aff01808541f0b0db41f881.
