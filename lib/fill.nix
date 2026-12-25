file: names: values:
builtins.replaceStrings names (map (import ./coerce-string.nix) values) (builtins.readFile file)
