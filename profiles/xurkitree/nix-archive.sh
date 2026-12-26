nix copy --to 'file://@archiveDir@?compression=zstd' \
  /nix/var/nix/profiles/system-*-link \
  /home/@username@/.local/state/nix/profiles/*-link
