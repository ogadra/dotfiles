function emacs
  if contains -- --gui $argv
    set -l args (string match -v -- "--gui" $argv)
    emacsclient -c -n -a "" $args
  else
    emacsclient -t -a "" $argv
  end
end
