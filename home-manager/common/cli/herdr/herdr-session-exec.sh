printf '\033]1337;SetUserVar=herdr_session=%s\007' "$(printf %s "$1" | @coreutils@/bin/base64)"
exec @herdrBin@ --session "$1"
