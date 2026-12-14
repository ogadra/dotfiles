(
  _file="@0@"
  _nix=@1@
  mkdir -p "$(dirname "$_file")"
  if [ -f "$_file" ] && ! [ -L "$_file" ]; then
    @2@ -s '.[0] * .[1]' "$_file" - <<< "$_nix" > "$_file.tmp" && mv "$_file.tmp" "$_file"
  else
    rm -f "$_file"
    printf '%s' "$_nix" > "$_file"
  fi
)
