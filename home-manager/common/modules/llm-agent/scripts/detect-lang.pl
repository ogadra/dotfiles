use strict;
use warnings;
use open qw(:std :encoding(UTF-8));

my ($ja, $en) = (0, 0);
while (<>) {
    my $ja_chars = () = /\p{Hiragana}|\p{Katakana}|\p{Han}/g;
    my $en_words = () = /[A-Za-z]+/g;
    if (/[A-Za-z]+(?:\s+[A-Za-z]+){3,}/ && $en_words > $ja_chars) {
        $en++;
    } elsif ($ja_chars) {
        $ja++;
    }
}

unless ($ja + $en) {
    print STDERR "detect-lang.pl: no Japanese or English prose to classify\n";
    exit 1;
}
my $min = $ja < $en ? $ja : $en;
print $min / ($ja + $en) >= 0.05 ? "ja en" : $ja >= $en ? "ja" : "en";
