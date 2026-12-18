{
  lib,
  stdenv,
  fetchurl,
  runCommand,
  rustPlatform,
  pkg-config,
  protobuf,
  cmake,
  jemalloc,
  libgit2,
  oniguruma,
  openssl,
  sqlite,
  zlib,
  zstd,
  src,
}:
let
  # xai-grok-tools and xai-grok-shell build.rs pin ripgrep 15.0.0 (2025-10-16) and download that release.
  rgVersion = "15.0.0";
  rgAsset =
    {
      x86_64-linux = {
        triple = "x86_64-unknown-linux-musl";
        hash = "sha256-JTrQ/V/vDWTLpWxw3M2swZFtTtcK0FfMUl/NsMO70qc=";
      };
      aarch64-darwin = {
        triple = "aarch64-apple-darwin";
        hash = "sha256-mLsuYecne6DqctKuJZJJf9jSlAk0oWsSJEjTAqZjfjs=";
      };
    }
    .${stdenv.hostPlatform.system};
  rg = runCommand "ripgrep-${rgVersion}-${rgAsset.triple}" { } (
    builtins.replaceStrings [ "@src@" "@rgVersion@" "@triple@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (fetchurl {
          url = "https://github.com/BurntSushi/ripgrep/releases/download/${rgVersion}/ripgrep-${rgVersion}-${rgAsset.triple}.tar.gz";
          hash = rgAsset.hash;
        })
        (rgVersion)
        (rgAsset.triple)
      ]
    ) (builtins.readFile ./rg.sh)
  );
  grokJemalloc =
    if stdenv.hostPlatform.isLinux then
      jemalloc
    else
      (jemalloc.override { stripPrefix = false; }).overrideAttrs (old: {
        configureFlags = old.configureFlags ++ [
          "--with-jemalloc-prefix=_rjem_"
          "--with-private-namespace=_rjem_"
        ];
      });
in
rustPlatform.buildRustPackage {
  pname = "grok";
  # xai-grok-pager-bin version in grok-build 2bdd1d6 (2026-09-29).
  version = "1.0.45";

  inherit src;

  patches = [
    ./emacs-keys.patch
    # Bare `grok -r` opens the session picker. Ctrl+N and Ctrl+P move in that list.
    ./session-picker.patch
  ];

  cargoLock = {
    lockFile = "${src}/Cargo.lock";
    outputHashes = {
      "async-openai-0.33.1" = "1rprgphfxrjaf0wr9hb25x7f3nph5ygr7nanjn5a8kvlirdbsam4";
      "nucleo-0.5.0" = "1ms8l5cr1lbv98nv3bfvfr3d10ajnn94zab9mnpi5giw2a6a1m6f";
    };
  };

  # Install only the TUI binary; the workspace also contains unrelated crates.
  cargoBuildFlags = [
    "-p"
    "xai-grok-pager-bin"
  ];

  nativeBuildInputs = [
    pkg-config
    protobuf
    cmake
  ]
  ++ lib.optionals (!stdenv.hostPlatform.isLinux) [
    rustPlatform.bindgenHook
  ];

  # cargoSetupHook rejects the vendored copies of these libraries.
  buildInputs = [
    grokJemalloc
    # 1.9.7 is inside libgit2-sys 0.18's accepted range 1.9.0..1.10.0.
    libgit2
    oniguruma
    openssl
    sqlite
    zlib
    zstd
  ];

  env = {
    # prost-build runs $PROTOC when the binary exists and --version succeeds.
    PROTOC = "${protobuf}/bin/protoc";
    # openssl-sys links pkgs.openssl instead of compiling its bundled copy.
    OPENSSL_NO_VENDOR = "1";
    # cargoSetupHook points JEMALLOC_OVERRIDE at an empty path. nixpkgs jemalloc 5.4.0 is built with --enable-prof.
    JEMALLOC_OVERRIDE = "${lib.getLib grokJemalloc}/lib/libjemalloc${stdenv.hostPlatform.extensions.sharedLibrary}";
    # Release builds download rg. The sandbox has no network, so both build scripts copy this file instead.
    GROK_TOOLS_BUNDLE_RG_PATH = "${rg}/rg";
    GROK_SHELL_BUNDLE_RG_PATH = "${rg}/rg";
  };

  # Tests still assert the chords emacs-keys.patch removes.
  doCheck = false;

  postInstall = builtins.readFile ./postInstall.sh;

  meta = {
    description = "Grok Build CLI";
    license = lib.licenses.asl20;
    mainProgram = "grok";
  };
}
