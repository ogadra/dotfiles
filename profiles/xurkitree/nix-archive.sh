nix copy --to 'file://@0@?compression=zstd' \
  /nix/var/nix/profiles/system-*-link \
  /home/@1@/.local/state/nix/profiles/*-link
