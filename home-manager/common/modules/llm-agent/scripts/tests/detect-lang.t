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

is_majority qq{Rows with neither a result nor an assignee come to 177 across 6 sheets.\n}
          . qq{| 置き配コンパクト | 107 | No.116〜230, excluding the prep rows. |\n}
          . qq{| 特典抽選検証 | 23 | No.4〜12 (registering) |\n}
          . qq{- FC連携検証: all 28 rows are 上條's.\n}
          . qq{The orch-sheet-count lane is finished.\n},
    'en', 'with --majority, an English reply whose tables hold Japanese names is English';

is_majority "PRを作りました。\nビルドは全プロファイルで通りました。\nThe build passed on every profile.\n", 'ja',
    'with --majority, a Japanese reply quoting one English line is Japanese';

is_majority "原因は `detect-lang` の出力です。表に日本語が入ると `ja en` を返します。\n"
          . "home-manager/common/modules/llm-agent/scripts/japanese-gate.sh の判定を直しました。\n"
          . "```\nlang=\$(detect-lang --majority)\nprintf 'Blocked: the reply is written in English.'\n```\n"
          . "| No. | Sheet | Assignee |\n|---|---|---|\n| 352 | Tienda 基本検証 | 牧島 |\n",
    'ja', 'with --majority, a Japanese reply with code, paths and an English table is Japanese';

subtest 'text without prose fails' => sub {
    my ($status, undef, $stderr) = detect("v1.0.0\n");
    is $status, 1, 'exits 1';
    like $stderr, qr/no Japanese or English prose to classify/, 'says there is no prose';
};

done_testing;
