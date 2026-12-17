#!/usr/bin/perl
# Scratch harness (not submitted): evaluate a checkout's main.pm with the
# given job settings and print the scheduled test modules, using the real
# os-autoinst autotest/testapi code. Usage: schedule_harness.pl CASEDIR JSON
use strict;
use warnings;
use lib '/usr/lib/os-autoinst';
use JSON::PP qw(decode_json);
use bmwqemu;

my ($casedir, $settings) = @ARGV;
%bmwqemu::vars = (%{decode_json($settings)}, CASEDIR => $casedir, PRODUCTDIR => $casedir);
chdir $casedir or die "chdir $casedir: $!";
unshift @INC, "$casedir/lib";
require autotest;
require testapi;
my $ret = do "$casedir/main.pm";
die "main.pm: $@" if $@;
print join(' ', map { $_->{fullname} } @autotest::testorder), "\n";
