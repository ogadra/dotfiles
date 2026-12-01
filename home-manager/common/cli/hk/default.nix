{ lib, pkgs, ... }:
let
  hk = "${pkgs.hk}/bin/hk";
  bash = "${pkgs.bash}/bin/bash";
  configPkl = "package://github.com/jdx/hk/releases/download/v${pkgs.hk.version}/hk@${pkgs.hk.version}#/Config.pkl";

  events = [
    "commit-msg"
    "pre-commit"
    "pre-push"
    "prepare-commit-msg"
  ];

  lefthookRun = ./lefthook-run.sh;
in
{
  home.packages = [
    pkgs.hk
    pkgs.lefthook
  ];

  programs.git.settings.hook = lib.listToAttrs (
    map (
      event:
      lib.nameValuePair "hk-${event}" {
        command = "${hk} run ${event} --from-hook" + lib.optionalString (event == "pre-commit") " --staged";
        inherit event;
      }
    ) events
  );

  xdg.configFile."hk/config.pkl".text = ''
    amends "${configPkl}"

    hooks {
      ["commit-msg"] {
        steps {
          ["llm-agent-commit-msg"] {
            profiles = List("llm-agent")
            exclusive = true
            check = #"${bash} ${../../modules/llm-agent/hooks/commit-msg} "$COMMIT_MSG_FILE""#
            env {
              ["COMMIT_MSG_FILE"] = "{{commit_msg_file}}"
            }
          }
        }
      }
      ["pre-commit"] {
        steps {
          ["gitleaks"] {
            check = "${pkgs.gitleaks}/bin/gitleaks protect --staged --redact --no-banner"
          }
        }
      }
      ["pre-push"] {
        steps {
          ["signature"] {
            check = "${bash} ${./check-signatures.sh}"
            env {
              ["HOOK_STDIN"] = "{{hook_stdin}}"
            }
          }
        }
      }
    }
  '';

  xdg.configFile."hk.pkl".text = ''
    amends "${configPkl}"

    hooks {
      ["commit-msg"] {
        steps {
          ["lefthook"] {
            check = #"${bash} ${lefthookRun} commit-msg "$COMMIT_MSG_FILE""#
            env {
              ["COMMIT_MSG_FILE"] = "{{commit_msg_file}}"
            }
          }
        }
      }
      ["pre-commit"] {
        steps {
          ["lefthook"] {
            check = "${bash} ${lefthookRun} pre-commit"
          }
        }
      }
      ["pre-push"] {
        steps {
          ["lefthook"] {
            check = #"printf '%s' "$HOOK_STDIN" | ${bash} ${lefthookRun} pre-push $HOOK_ARGS"#
            env {
              ["HOOK_ARGS"] = "{{hook_args}}"
              ["HOOK_STDIN"] = "{{hook_stdin}}"
            }
          }
        }
      }
      ["prepare-commit-msg"] {
        steps {
          ["lefthook"] {
            check = "${bash} ${lefthookRun} prepare-commit-msg $HOOK_ARGS"
            env {
              ["HOOK_ARGS"] = "{{hook_args}}"
            }
          }
        }
      }
    }
  '';
}
