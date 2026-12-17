#!/usr/bin/perl
# Scratch harness (not submitted): run tests/check_packages_versions.pm from a
# checkout against one sut_packages.txt, with only record_info and
# get_required_var stubbed. Usage: replay_module.pl CASEDIR LIST_FILE
use strict;
use warnings;
use File::Temp qw(tempdir);

my ($casedir, $list) = @ARGV;

package testapi {
    use Exporter 'import';
    our @EXPORT = qw(get_required_var record_info);
    our %vars;
    sub get_required_var { $vars{$_[0]} // die "missing var $_[0]" }
    sub record_info {
        my ($title, $text, %args) = @_;
        print "record_info($title, result => " . ($args{result} // 'ok') . "):\n$text";
    }
}
package basetest { sub new { bless {}, shift } }
$INC{'testapi.pm'} = 1;
$INC{'basetest.pm'} = 1;

package main;
$testapi::vars{CASEDIR} = $casedir;
my $dir = tempdir(CLEANUP => 1);
symlink($list, "$dir/sut_packages.txt") or die "symlink: $!";
chdir $dir or die "chdir: $!";
eval "package check_packages_versions; require '$casedir/tests/check_packages_versions.pm'; 1" or die $@;
if (eval { check_packages_versions->new->run; 1 }) {
    print "RESULT: passed\n";
} else {
    my $err = $@;
    $err =~ s/ at \S+ line \d+\.\n//;
    print "RESULT: failed: $err\n";
}
