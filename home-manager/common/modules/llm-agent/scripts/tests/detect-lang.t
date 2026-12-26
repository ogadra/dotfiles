use strict;
use warnings;
use utf8;
use FindBin;
use IPC::Open3;
use Symbol qw(gensym);
use Test::More;

my $detect_lang = "$FindBin::Bin/../detect-lang.pl";

sub detect {
    my ($text, @args) = @_;
    my $pid = open3(my $in, my $out, my $err = gensym, 'perl', $detect_lang, @args);
    binmode $in, ':encoding(UTF-8)';
    print $in $text;
    close $in;
    my $stdout = do { local $/; <$out> };
    my $stderr = do { local $/; <$err> };
    waitpid $pid, 0;
    return ($? >> 8, $stdout, $stderr);
}

sub is_lang {
    my ($text, $lang, $name) = @_;
    my ($status, $stdout, $stderr) = detect($text);
    subtest $name => sub {
        is $status, 0, 'exits 0' or diag $stderr;
        is $stdout, $lang, "prints $lang";
    };
}

is_lang qq{Rewrite the "結果" section to match the library order.\n}, 'en',
    'an English line quoting a Japanese word is English';

is_lang qq{I made the skill change. The push is on hold until the design docs are updated.\n}
      . qq{- **"結果" section in all three docs:** rewrite it to the order v1.0.0 actually checks.\n},
    'en', 'an English reply with a Japanese word in a bullet is English';

is_lang "PHPStan と lint は通っています。`AuditResult::markFailure(request())` を入れました。\n", 'ja',
    'a Japanese reply with code identifiers is Japanese';

is_lang "エラーは「No principal matched for this key」と出て、署名の検証に失敗しました。\n", 'ja',
    'a Japanese line quoting an English phrase is Japanese';

is_lang "PRを作りました。\n", 'ja', 'Japanese without English is Japanese';

is_lang "The build passed on every profile.\n", 'en', 'English without Japanese is English';

is_lang "PRを作りました。\nThe build passed on every profile.\n", 'ja en',
    'text mixing Japanese and English lines is both';

sub is_majority {
    my ($text, $lang, $name) = @_;
    my ($status, $stdout, $stderr) = detect($text, '--majority');
    subtest $name => sub {
        is $status, 0, 'exits 0' or diag $stderr;
        is $stdout, $lang, "prints $lang";
    };
}

is_majority qq{The table lists three items and their counts.\n}
          . qq{| 項目甲 | 107 | The first value in the list. |\n}
          . qq{| 項目乙 | 23 | The second value (pending) |\n}
          . qq{- 項目丙: all 28 values are empty.\n}
          . qq{The check is finished.\n},
    'en', 'with --majority, an English reply whose tables hold Japanese names is English';

is_majority "PRを作りました。\nビルドは全プロファイルで通りました。\nThe build passed on every profile.\n", 'ja',
    'with --majority, a Japanese reply quoting one English line is Japanese';

is_majority "原因は `command` の出力です。表に日本語が入ると `value` を返します。\n"
          . "path/to/script.sh の判定を直しました。\n"
          . "```\nvalue=\$(command --option)\nprintf 'This line is written in English.'\n```\n"
          . "| No. | Name | Value |\n|---|---|---|\n| 1 | Alpha 項目 | 値 |\n",
    'ja', 'with --majority, a Japanese reply with code, paths and an English table is Japanese';

subtest 'text without prose fails' => sub {
    my ($status, undef, $stderr) = detect("v1.0.0\n");
    is $status, 1, 'exits 1';
    like $stderr, qr/no Japanese or English prose to classify/, 'says there is no prose';
};

done_testing;
