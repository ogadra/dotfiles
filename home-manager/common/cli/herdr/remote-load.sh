case "$(uname)" in
Darwin)
@darwinLoad@
  ;;
*)
@linuxLoad@
  ;;
esac
