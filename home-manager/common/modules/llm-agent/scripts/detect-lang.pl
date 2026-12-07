use strict;
use warnings;
use open qw(:std :encoding(UTF-8));

my ($ja, $en) = (0, 0);
while (<>) {
    if (/\p{Hiragana}|\p{Katakana}|\p{Han}/) {
        $ja++;
    } elsif (/[A-Za-z]+(?:\s+[A-Za-z]+){3,}/) {
        $en++;
    }
}

unless ($ja + $en) {
    print STDERR "detect-lang.pl: no Japanese or English prose to classify\n";
    exit 1;
}
my $min = $ja < $en ? $ja : $en;
print $min / ($ja + $en) >= 0.05 ? "ja en" : $ja >= $en ? "ja" : "en";
