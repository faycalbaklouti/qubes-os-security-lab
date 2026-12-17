use base "basetest";
use strict;
use testapi;
use Mojo::File qw(path);

# Scratch parent job for a private openQA run: writes a recorded
# sut_packages.txt into the pool directory, as upload_packages_versions does.
sub run {
    my $src = get_required_var("REPLAY_PACKAGES");
    path("sut_packages.txt")->spew(path($src)->slurp);
    record_info("replayed", $src);
}

1;
