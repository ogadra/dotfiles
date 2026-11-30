{ ... }:
{
  system.defaults.CustomUserPreferences.NSGlobalDomain.NSUserKeyEquivalents = {
    "画面をロック" = "^" + builtins.fromJSON ''"\uf70d"'';
    "システム終了..." = "^$" + builtins.fromJSON ''"\u0004"'';
    "ページを再読み込み" = builtins.fromJSON ''"\u0008"'';
  };
}
