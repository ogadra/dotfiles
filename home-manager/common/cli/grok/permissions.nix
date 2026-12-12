{ isucon }:
{
  # Grok uses Claude's Bash() rules; deny still wins while permission_mode is always-approve.
  allow = [
    "Bash(git push origin:*)"
    "Bash(git push -u origin:*)"
  ];
  deny =
    if isucon then
      [ ]
    else
      [
        "Bash(sudo :*)"
        "Bash(find :* -delete:*)"
        "Bash(xargs rm:*)"
        "Bash(git commit -a:*)"
        "Bash(git add .)"
        "Bash(git add -u)"
        "Bash(git add -A)"
      ];
}
