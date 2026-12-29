#!/usr/bin/perl
# Makes the cable faster while Techstream runs: hold-port.pl <port> <pid to follow>
# 1. The FT232R holds short replies back for 16 ms. This sets it to 2 ms. macOS passes the number to the chip
#    unchanged, so it is in milliseconds, although ioss.h says microseconds.
# 2. macOS takes half a second to close a serial port, but only for the last program that has it open.
#    Techstream closes the port often, so this keeps it open too.
use strict; use warnings; use Fcntl;
use constant { IOSSDATALAT => 0x80085400, TIOCMGET => 0x4004746a };
my ($port, $pid) = @ARGV; die "usage: hold-port.pl <port> <pid>\n" unless $pid;
$| = 1; my $fh;
while (kill 0, $pid) {
    if ($fh) {
        my $lines = pack 'i', 0;
        if (!ioctl $fh, TIOCMGET, $lines) { print "cable gone\n"; close $fh; undef $fh; }
    } elsif (-e $port) {
        if (sysopen $fh, $port, O_RDWR | O_NOCTTY | O_NONBLOCK) {
            my $ms = pack 'Q', 2;
            print ioctl($fh, IOSSDATALAT, $ms) ? "holding $port, latency 2 ms\n" : "holding $port, latency not set: $!\n";
        } else { undef $fh; }
    }
    sleep 1;
}
