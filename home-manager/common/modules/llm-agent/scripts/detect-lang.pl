use strict;
use warnings;
use open qw(:std :encoding(UTF-8));

my $majority = @ARGV && $ARGV[0] eq '--majority' ? shift : 0;

my ($ja, $en) = (0, 0);
my ($hiragana, $words) = (0, 0);
my $in_fence = 0;
while (<>) {
    my $ja_chars = () = /\p{Hiragana}|\p{Katakana}|\p{Han}/g;
    my $en_words = () = /[A-Za-z]+/g;
    if (/[A-Za-z]+(?:\s+[A-Za-z]+){3,}/ && $en_words > $ja_chars) {
        $en++;
    } elsif ($ja_chars) {
        $ja++;
    }

    if (/^\s*```/) {
        $in_fence = !$in_fence;
        next;
    }
    next if $in_fence;
    (my $prose = $_) =~ s/`[^`]*`//g;
    $prose =~ s{\S*[/_:.]\S*[A-Za-z]\S*|\S*[A-Za-z]\S*[/_:.]\S*}{}g;
    $hiragana += () = $prose =~ /\p{Hiragana}/g;
    $words += () = $prose =~ /[A-Za-z]+/g;
}

unless ($ja + $en) {
    print STDERR "detect-lang.pl: no Japanese or English prose to classify\n";
    exit 1;
}
if ($majority) {
    print $hiragana >= $words ? "ja" : "en";
    exit 0;
}
my $min = $ja < $en ? $ja : $en;
print $min / ($ja + $en) >= 0.05 ? "ja en" : $ja >= $en ? "ja" : "en";
