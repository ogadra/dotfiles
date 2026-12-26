set -u
mode=$1
shift
remote_command=
if [ "$mode" != dest ]; then
  remote_command=${1:?}
fi
pid=${HERDR_ACTIVE_PANE_SSH_PID:?}
@readArgv@
opts=()
dest=
set -- "${argv[@]:1}"
takes_value=BbcDEeFIiJLlmOoPpQRSWw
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
    while [ -n "$flags" ]; do
      flag=${flags:0:1}
      flags=${flags:1}
      case $flag in
      [$takes_value])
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
control_dir="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/herdr-ssh"
mkdir -p -m 700 "$control_dir"
exec @openssh@/bin/ssh -o BatchMode=yes -o ConnectTimeout=3 -o ControlMaster=auto -o "ControlPath=$control_dir/%C" -o ControlPersist=60 "${opts[@]}" "$dest" "$remote_command"
