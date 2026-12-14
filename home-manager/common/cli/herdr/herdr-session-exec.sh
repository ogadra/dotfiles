printf '\033]1337;SetUserVar=herdr_session=%s\007' "$(printf %s "$1" | @0@/bin/base64)"
exec @1@ --session "$1"
