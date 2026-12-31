{ pkgs, ... }:
let
  fill = import ../../../../lib/fill.nix;
  localServices = import ../../../../lib/local-services.nix;
  # A prebuilt image instead of nixpkgs' comfyui, whose CUDA build is not in the public cache; the newer 20261104 tag is less than 3 days old
  image = "yanwk/comfyui-boot:cu130-slim-v2-20261027@sha256:9c222bf018d44b9490a1e21f832e6555f4845ebd34c57cb2371a6fb246f99e98";

  # Same cap as strata-serve: this swapless 62 GiB PC froze when one process took nearly all RAM
  memoryMax = "44g";

  # Models, outputs and custom nodes live here, so a new image keeps them
  dataDir = "Documents/ComfyUI";

  # Outside /root/ComfyUI because the image's startup chowns everything mounted under it to root, which would stop the user adding checkpoints
  extraModelPaths = ./extra_model_paths.yaml;

  # Strata's unload URL carries strata's port, so the gate is filled before it is mounted into the container
  strataGate = pkgs.replaceVars ./strata_gate.py {
    strataPort = toString localServices.strataPort;
  };

  # A foreground command instead of a service, so ComfyUI only holds RAM while wanted; it shares the GPU with strata-serve through strata_gate.py
  comfyuiServe = pkgs.writeShellApplication {
    name = "comfyui-serve";
    text =
      fill ./comfyui-serve.sh
        [
          "@dataDir@"
          "@memoryMax@"
          "@extraModelPaths@"
          "@strataGate@"
          "@image@"
        ]
        [
          (dataDir)
          (memoryMax)
          (extraModelPaths)
          (strataGate)
          (image)
        ];
  };
in
{
  home.packages = [ comfyuiServe ];
}
