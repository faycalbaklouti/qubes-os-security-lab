@HW42 wrote:
> What we could do is add another table with a later priority that drops non-vif traffic, if nothing before allowed it. This still breaks use cases that rely on a accept policy. But it should work with dockers rule (untested).

Yeah, no that doesn't work. I got confused again how nftables priorities and accept/drop interact. Accept continues evaluation the next "base chain". So a later drop will break things. (As also pointed out above by @faycalbaklouti)
