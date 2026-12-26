v:
if builtins.isPath v then
  "${v}"
else if builtins.isString v then
  v
else
  "${v}"
