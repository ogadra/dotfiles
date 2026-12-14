set -u
mode=$1
shift
pid=${HERDR_ACTIVE_PANE_SSH_PID:?}
@readArgv@
opts=()
dest=
set -- "${argv[@]:1}" "$@"
while [ $# -gt 0 ]; do
  case $1 in
  --)
    dest=${2:-}
    shift 2
    break
    ;;
  -*)
    opts+=("$1")
    flags=${1#-}
    # These are ssh's options that take a value; one that ends the cluster takes the next argument
    while [ -n "$flags" ]; do
      flag=${flags:0:1}
      flags=${flags:1}
      case $flag in
      [BbcDEeFIiJLlmOoPpQRSWw])
        if [ -z "$flags" ]; then
          shift
          opts+=("${1:-}")
        fi
        break
        ;;
      esac
    done
    shift
    ;;
  *)
    dest=$1
    shift
    break
    ;;
  esac
done
[ -n "$dest" ] || exit 1
if [ "$mode" = dest ]; then
  printf '%s\n' "$dest"
  exit
fi
# The status commands' own connections share one master per host, so polling every second does not log in again each time
control_dir="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/herdr-ssh"
mkdir -p -m 700 "$control_dir"
# Only the arguments the pane's ssh received after its destination are dropped, which are the remote command
exec @openssh@/bin/ssh -o BatchMode=yes -o ConnectTimeout=3 -o ControlMaster=auto -o "ControlPath=$control_dir/%C" -o ControlPersist=60 "${opts[@]}" "$dest" "${@: -1}"
