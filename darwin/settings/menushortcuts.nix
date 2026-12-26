{ ... }:
{
  system.defaults.CustomUserPreferences.NSGlobalDomain.NSUserKeyEquivalents = {
    "システム終了..." = "^$" + builtins.fromJSON ''"\u0004"'';
    "ページを再読み込み" = builtins.fromJSON ''"\u0008"'';
  };
}
