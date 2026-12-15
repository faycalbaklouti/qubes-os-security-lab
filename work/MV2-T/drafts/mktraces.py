#!/usr/bin/env python3
"""usage: mktraces.py <e2e/fw/out dir> <e2e/dh/out dir> <output dir> (writes traces-243.md, traces-244.md, traces-dh14.md)"""
import os
import re
import sys

fw, dh, outdir = sys.argv[1:4]
SUBS = [(re.compile(r"\bperf3bm\b"), "bare-metal host 2"),
        (re.compile(r"\b198\.244\.200\.57\b"), "<lab-host-ip>"),
        (re.compile(r"\bqubes-lab-aws2\b"), "lab host")]


def scrub(t):
    for rx, rep in SUBS:
        t = rx.sub(rep, t)
    return t


def read(path):
    return scrub(open(path, errors="replace").read().rstrip("\n")) if os.path.isfile(path) else None


def block(summary, parts):
    body = "\n\n".join(p for p in parts if p)
    fence = "````" if "```" in body else "```"
    return f"<details><summary>{summary}</summary>\n\n{fence}text\n{body}\n{fence}\n\n</details>\n"


def fwcase(name, with_reload=False):
    d = os.path.join(fw, name)
    parts = [read(os.path.join(d, "run.txt"))]
    if with_reload:
        parts.append(read(os.path.join(d, "reload.txt")))
    return parts


def write(name, blocks):
    p = os.path.join(outdir, name)
    open(p, "w").write("\n".join(blocks))
    print(p, os.path.getsize(p))


os.makedirs(outdir, exist_ok=True)
write("traces-243.md", [
    block("#238 point 1, <code>accept proto=udp specialtarget=dns</code>, <code>drop</code>: main, then #243",
          fwcase("A-238udp-main") + fwcase("A-238udp-pr243")),
    block("#238 point 1, <code>accept proto=tcp specialtarget=dns</code>, <code>drop</code>: main, then #243",
          fwcase("AT-238tcp-main") + fwcase("AT-238tcp-pr243")),
    block("Regression on #243: default rules, live rule change, DNS-only, ports and ICMP, dsthost rules",
          fwcase("C-normal-pr243", True) + fwcase("D-dnsonly-pr243") + fwcase("P-ports-pr243")
          + fwcase("B-dnsup-pr243") + fwcase("E-dnsup-pr243")),
])
write("traces-244.md", [
    block("#239 point 1, OpenBSD-like netvm: <code>drop dsthost=evil.example</code>, <code>accept</code>, then <code>accept dsthost=good.example</code>, <code>drop</code>; main, then #244",
          fwcase("F-B-dnsup-main") + fwcase("F-B-dnsup-pr244") + fwcase("F-E-dnsup-main") + fwcase("F-E-dnsup-pr244")),
    block("#239 point 2, DNS not answering: <code>drop dsthost=evil.example</code>, <code>accept</code>; main, then #244 (normal netvm, then OpenBSD-like)",
          fwcase("B-dnsdown-main") + fwcase("B-dnsdown-pr244") + fwcase("F-B-dnsdown-main") + fwcase("F-B-dnsdown-pr244")),
    block("Regression on #244: default rules and live rule change (both topologies), dsthost rules with DNS up, unresolved accept rule, NXDOMAIN/NODATA",
          fwcase("C-normal-pr244", True) + fwcase("F-C-normal-pr244", True) + fwcase("B-dnsup-pr244")
          + fwcase("E-dnsup-pr244") + fwcase("E-dnsdown-pr244") + fwcase("N-nxnodata-pr244") + fwcase("F-N-nxnodata-pr244")),
])
write("traces-244-comment.md", [
    block("#239 point 1, OpenBSD-like netvm: <code>drop dsthost=evil.example</code>, <code>accept</code>, then <code>accept dsthost=good.example</code>, <code>drop</code>; main, then #244",
          fwcase("F-B-dnsup-main") + fwcase("F-B-dnsup-pr244") + fwcase("F-E-dnsup-main") + fwcase("F-E-dnsup-pr244")),
    block("#239 point 2, normal netvm with DNS not answering: <code>drop dsthost=evil.example</code>, <code>accept</code>; main, then #244",
          fwcase("B-dnsdown-main") + fwcase("B-dnsdown-pr244")),
    block("Regression on #244: default rules and a live rule change, normal netvm and OpenBSD-like netvm",
          fwcase("C-normal-pr244", True) + fwcase("F-C-normal-pr244", True)),
])
write("traces-dh14.md", [
    block("main 2ea93b74 (qubes-dnshole.xen 59ae6ee6...), deny mode and <code>--pass=true</code>",
          [read(os.path.join(dh, "versions.txt")), read(os.path.join(dh, "main", "run.txt")), read(os.path.join(dh, "main-pass", "run.txt"))]),
    block("#14 db3cdc8d (qubes-dnshole.xen ecd2a971...), deny mode and <code>--pass=true</code>",
          [read(os.path.join(dh, "pr14", "run.txt")), read(os.path.join(dh, "pr14-pass", "run.txt"))]),
])
