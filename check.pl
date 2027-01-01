#!/usr/bin/perl
# Local, read-only triage. No network calls, file writes or identifier output by design.
use strict;
use warnings;
die "No arguments accepted. See README.md.\n" if @ARGV;
die "Home directory unavailable.\n" unless defined $ENV{HOME} && length $ENV{HOME};
sub incomplete { print STDERR "$_[0] Inconclusive.\n"; exit 2 }
my $dir = $ENV{HOME};
incomplete("An absolute home path is required.") unless $dir =~ m{^/};
for my $part ('Library','Application Support','Claude','Cache','Cache_Data') {
    $dir .= "/$part";
    if ($part eq 'Cache' && -l $dir) {
        my $target = readlink($dir);
        incomplete("Unexpected cache link.") unless defined($target) && $target eq 'Cache.noindex';
        # Use the fixed sibling directly. Never traverse the link itself.
        $dir .= '.noindex';
    }
    incomplete("A cache path component is a symlink.") if -l $dir;
}
opendir(my $dh, $dir) or incomplete("Standard Claude Desktop cache absent or inaccessible.");
my ($read,$skip,$hits)=(0)x3;
sub decode_value {
    my ($v)=@_;
    $v =~ tr/+/ /;
    $v =~ s/%([0-9A-Fa-f]{2})/chr(hex($1))/eg;
    return $v;
}
while (defined(my $name = readdir $dh)) {
    next unless $name =~ /\A[0-9a-f]{16}_0\z/i;
    my $path = "$dir/$name";
    if (-l $path || !-f $path) { $skip++; next }
    open(my $fh, '<:raw', $path) or do { $skip++; next };
    my $n = read($fh, my $buf, 262144);
    close $fh;
    if (!$n) { $skip++; next }
    $read++;
    while ($buf =~ m{https://s-cdn\.anthropic\.com/images/[^?\x00-\x20]+\.gif\?([^\x00-\x20"<>]+)}ig) {
        my $q=$1;
        $hits++;
        my @titles;
        my %paths;
        my %ids;
        my $id=0;
        for my $field (split /&/, $q) {
            my ($key,$val)=split /=/, $field, 2;
            next unless defined $val;
            $id=1 if $key =~ /\A(?:ui|uu|S)\z/ && length $val;
            $ids{$key}=1 if $key =~ /\A(?:ui|uu|S)\z/ && length $val;
            my $link=decode_value($val);
            $link=decode_value($link) if $link =~ /^https?%3A/i;
            if ($key ne 't' && $link =~ m{^https?://claude\.ai(?:[/?#]|$)}i) {
                my $route=$link =~ m{^https?://claude\.ai/([^/?#]+)}i ? lc($1) : 'home';
                $paths{$route =~ /^(?:chat|project|projects|new|settings|login|artifacts|home|chats)$/ ? $route : 'other'}=1;
            }
            next unless $key eq 't';
            my $t=decode_value($val);
            push @titles, $t =~ /^\s*$/ ? 'blank' :
                $t =~ /^\s*(?:(?:Claude|New chat|New session|Projects|Chats|Settings|Login|Log in|Sign in|Artifacts|Welcome)(?: [-|] Claude)?)\s*$/i ? 'generic' : 'unclassified';
        }
        print "Recognised route categories: ", (join(',',sort keys %paths)||'none'), " | ID keys: ", (join(',',sort keys %ids)||'none'), "\n";
        my $chat=$paths{chat} ? 'yes':'no';
        my $ok=$buf =~ m{HTTP/\d(?:\.\d)? 200\b} ? 'yes':'no';
        my $sift=$buf =~ /Sift Science/i ? 'yes':'no';
        print "Match $hits | title: ", (@titles ? join(',',@titles) : 'absent'),
              " | chat path: $chat | ID field: ", ($id?'yes':'no'),
              " | HTTP 200: $ok | Sift Science: $sift\n";
    }
}
closedir $dh;
print "Read: $read | Skipped: $skip | GIF URL matches: $hits\n";
if (!$read) { print "No eligible files read. Inconclusive.\n"; exit 2 }
print "Markers only. Unclassified does not establish a private title.\n";
print "Zero matches cannot exclude earlier sharing.\n";
exit($skip ? 2 : 0);
