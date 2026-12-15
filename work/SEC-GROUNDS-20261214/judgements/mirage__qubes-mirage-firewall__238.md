# mirage/qubes-mirage-firewall#238

rules.ml: specialtarget=dns combined with proto=udp/tcp skips DNS IP and port-53 checks (plus inter-client forwarding) [sec:mid]

Decision: left as is.

Lead says a rule combining specialtarget=dns with proto=udp/tcp matches all UDP/TCP traffic to any destination instead of the DNS resolvers on port 53, i.e. a client qube restricted to DNS can reach anything; the bare-metal packet check is in our comment. Follow-up outside this lane: the 'Update (12 Dec)' line still says item 1 is fixed in #242, which is now closed; palainp's #243 is the open fix.
