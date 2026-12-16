{ lib, pkgs, ... }:
let
  # v0.2.10 was released less than 3 days ago
  version = "0.2.9";
  # Control and engine versions shipped in the v0.2.9 release
  componentVersion = "0.1.55";
  engineFolder = "${componentVersion}-linux-x86_64-cuda-cuda13";

  releaseUrl = "https://github.com/Niko1221/Strata/releases/download/v${version}";

  # runCommand skips fixup, which would otherwise patchelf and strip the bundled relocatable CPython
  strataControl = pkgs.runCommand "strata-control-${componentVersion}" { } (
    builtins.replaceStrings [ "@src@" ] (map (import ../../../../lib/coerce-string.nix) [
      (pkgs.fetchurl {
        url = "${releaseUrl}/strata-control-${componentVersion}-linux-x86_64.tar.gz";
        hash = "sha256-UHg9L6bG6Y6b3I1PZq0HBwax4fPl4ngsxZ/V2r2UiOg=";
      })
    ]) (builtins.readFile ./strataControl.sh)
  );

  # An FHS env instead of nix-ld, because the home-manager activation service and user units do not get NIX_LD
  strataCli = pkgs.buildFHSEnv {
    name = "strata";
    targetPkgs =
      pkgs: with pkgs; [
        stdenv.cc.cc.lib
        zlib
      ];
    runScript = "${strataControl}/bin/strata";
  };

  # The updater rejects feed entries whose real path leaves the feed folder, so copy the files instead of symlinking them
  strataFeed = pkgs.runCommand "strata-feed-${version}" { } (
    builtins.replaceStrings [ "@feed@" "@signature@" "@engine@" "@engineFolder@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.fetchurl {
          url = "${releaseUrl}/strata-feed.json";
          hash = "sha256-BcwbIofmn9FifP31/qzbJwj83Ub5pbnHf+a9tZK6QBQ=";
        })
        (pkgs.fetchurl {
          url = "${releaseUrl}/strata-feed.json.sig";
          hash = "sha256-1nGpXFjiPpotqWF3LtdkqX/BAV9f/KdC5/MWNryoTQo=";
        })
        (pkgs.fetchurl {
          url = "${releaseUrl}/strata-engine-${engineFolder}.tar.gz";
          hash = "sha256-zoayOyakUhoYcREwV1NLijTAHfCse5Fq3M+bHIwGj5I=";
        })
        (engineFolder)
      ]
    ) (builtins.readFile ./strataFeed.sh)
  );

  # Setup downloads the model into this data folder at its own pinned revision and SHA-256, because 84.5 GB in the closure overflows CI runners and cachix
  dataDir = "Documents/Strata";

  # Loopback only: Open WebUI in nixos/settings/programs/strata.nix is the one client and the LAN entry point
  servePort = 8792;

  # IQ3_S wants ~60 GiB of RAM on this swapless 62 GiB PC, which froze the desktop; 44 GiB leaves ~7 GiB above the desktop's usual ~11 GiB
  memoryMax = "44G";
  # Reclaim starts here, a little below the hard cap, so the page cache shrinks before anything is killed
  memoryHigh = "42G";

  strataServeInner = pkgs.writeShellScript "strata-serve-inner" (
    builtins.replaceStrings [ "@strataCli@" "@dataDir@" "@servePort@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (strataCli)
        (dataDir)
        (toString servePort)
      ]
    ) (builtins.readFile ./strata-serve-inner.sh)
  );

  # A foreground command in a transient scope: no service keeps the model resident, and unlike ulimit a cgroup counts the mmap'd page cache
  strataServe = pkgs.writeShellApplication {
    name = "strata-serve";
    runtimeInputs = [ pkgs.systemd ];
    text = builtins.replaceStrings [ "@memoryHigh@" "@memoryMax@" "@strataServeInner@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (memoryHigh)
        (memoryMax)
        (strataServeInner)
      ]
    ) (builtins.readFile ./strata-serve.sh);
  };
in
{
  home.packages = [
    strataCli
    strataServe
  ];

  # Hand the pinned feed to Strata's own updater rather than unpacking into components/, and only while no engine exists since a newer accepted feed refuses this one
  home.activation.installStrataEngine = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@strataCli@" "@strataFeed@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (strataCli)
        (strataFeed)
      ]
    ) (builtins.readFile ./installStrataEngine.sh)
  );
}
