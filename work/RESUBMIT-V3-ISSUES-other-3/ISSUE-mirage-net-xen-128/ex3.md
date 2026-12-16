<!-- source: https://github.com/mirage/mirage-net-xen/issues/24 -->
# Trailing junk on the end of packets?

Magnus writes

```
I've finally managed to set up an ARM system that can compile
successfully (based on the pre-built image with swap added and an NTP
client installed).  Compiling for unix now works perfectly fine,
albeit a bit slow.

The next step was to get mirage-www into a xen image.  I've
succesfully built and started the following two configurations:

MODE=xen FS=crunch NET=direct DHCP=true PORT=80
MODE=xen FS=crunch DEPLOY=true ADDR=192.168.0.21 MASK=255.255.255.0 GWS=192.168.0.1 PORT=80

In both cases I've modified www.xl to contain
...
```

and then follows up with hex dumps:

```
argh, it's all broken! len = 26 payload_len = 20

45 00 00 28 2b af 40 00 40 06 8d af c0 a8 00 0b
c0 a8 00 16 ea 30 00 50 d0 90 08 dc 1a fe 26 b0
50 11 00 e5 27 e1 00 00 00 00 00 00 00 00
argh, it's all broken! len = 26 payload_len = 20

(peering at the hex dump, with wikipedia in another window)

IP version = 4
Protocol = 6 = TCP
IHL = 5 words (ie no options)
...
```

It looks like netif is returning trailing junk? Or possibly the peer is sending ethernet frames padded with junk?
