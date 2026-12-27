#!/usr/bin/perl
use strict;
use warnings;
use Cwd qw(abs_path getcwd);
use File::Temp qw(tempdir);
use FindBin qw($RealBin);
use JSON::PP;
use lib "$RealBin/stubs", "$RealBin/../deps/usr/share/perl5";

my ($phase, $checkout) = @ARGV;
die "usage: $0 before|after [checkout]\n"
    unless @ARGV <= 2 && defined $phase && $phase =~ /\A(?:before|after)\z/;
my $tree = $phase eq 'before' ? 'before' : 'repo';
$ENV{CASEDIR} = abs_path($checkout // "$RealBin/../$tree") or die "checkout: $!";
my $module = "$ENV{CASEDIR}/tests/check_packages_versions.pm";
{
    package check_packages_versions;
    require $module;
}

my $dom0 = "Dom0: qubes-core-admin-client-4.3.36-1.fc41.noarch\n";
my $deb = "debian-13: ii  python3-qubesadmin  1:4.3.36-1+deb13u1  all  Qubes Admin API\n";
my $fedora = "fedora-44: qubes-core-admin-client-4.3.36-1.fc44.noarch\n";
my $arch = "archlinux: qubes-core-admin-client 4.3.36-1\narchlinux-minimal: qubes-core-admin-client 4.3.35-1\n";
my $win = "win10: \n";

# Expected observable result, exception without its source location, and API reports.
my $reason = 'no component found in more than one qube';
my $mismatch = 'some components have different versions in different qubes';
my $pass = ['PASS', '', []];
my $skip = ['SKIP', '', [['skip', $reason]]];
my $none = ['FAIL', $reason, []];
my $empty = ['FAIL', 'the parent job failed to list packages of win10', []];
my $failed = ['FAIL', 'the parent job failed to list packages of fedora-44', []];
my $missing = ['FAIL', q{Can't open file "sut_packages.txt": No such file or directory}, []];
my $deb_diff = ['FAIL', $mismatch, [['versions',
    "core-admin-client (python3-qubesadmin, qubes-core-admin-client):\n  4.3.35: debian-13\n  4.3.36: Dom0\n",
    result => 'fail']]];
my $rpm_diff = ['FAIL', $mismatch, [['versions',
    "core-admin-client (qubes-core-admin-client):\n  4.3.35: fedora-44\n  4.3.36: Dom0\n",
    result => 'fail']]];

my @cases = (
    ['1',  'RPM and dpkg match',    $dom0 . $deb,                          $pass,    $pass],
    ['2',  'RPM and dpkg mismatch', $dom0 . ($deb =~ s/36-/35-/r),        $deb_diff, $deb_diff],
    ['3',  'pacman only',           $arch,                                  $none,    $skip],
    ['4',  'Dom0 only',             $dom0,                                  $none,    $skip],
    ['5',  'empty Windows listing', $win,                                   $empty,   $skip],
    ['6',  'absent file',           undef,                                  $missing, $skip],
    ['7',  'explicit failure',      "fedora-44: failed\n",                  $failed,  $failed],
    ['8a', 'mixed match',           $dom0 . $win . $fedora,                 $empty,   $pass],
    ['8b', 'mixed mismatch',        $dom0 . $win . ($fedora =~ s/36-/35-/r), $empty,  $rpm_diff],
);

my $json = JSON::PP->new->canonical;
my $cwd = getcwd() or die "getcwd: $!";
my $errors = 0;
for my $case (@cases) {
    my ($id, $name, $input, $before, $after) = @$case;
    my $want = $phase eq 'before' ? $before : $after;
    my $dir = tempdir('case-XXXXXX', DIR => $RealBin, CLEANUP => 1);
    chdir $dir or die "chdir $dir: $!";
    if (defined $input) {
        open my $fh, '>', 'sut_packages.txt' or die "create: $!";
        print {$fh} $input or die "write: $!";
        close $fh or die "close: $!";
    }

    local @testapi::calls;
    my $returned = eval { check_packages_versions->new->run; 1 };
    my $exception = $@;
    chdir $cwd or die "chdir $cwd: $!";
    my $skipped = grep { $_->[0] eq 'skip' } @testapi::calls;
    my $result = !$returned ? 'FAIL' : $skipped ? 'SKIP' : 'PASS';
    my $message = $exception =~ s/ at \Q$module\E line \d+\.\n\z//r;
    my $got = [$result, $message, \@testapi::calls];
    my $verified = $json->encode($got) eq $json->encode($want);
    print $json->encode({
        phase => $phase, case => $id, name => $name, input => $input,
        result => $result, record_info => \@testapi::calls, exception => $exception,
        verified => $verified ? JSON::PP::true : JSON::PP::false,
    }), "\n";
    unless ($verified) {
        warn "case $id: expected ", $json->encode($want), "\n";
        ++$errors;
    }
}
exit($errors ? 1 : 0);
