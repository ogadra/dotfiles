if ! /usr/bin/security find-certificate -c "@identity@" "@keychain@" > /dev/null 2>&1; then
  _work=$(/usr/bin/mktemp -d /tmp/local-codesign-XXXXXX)
  _pass=$(/usr/bin/openssl rand -hex 16)
  /usr/bin/openssl req -newkey rsa:2048 -nodes -keyout "$_work/key.pem" \
    -x509 -days 7300 -out "$_work/cert.pem" -config @certRequest@
  /usr/bin/openssl pkcs12 -export -inkey "$_work/key.pem" -in "$_work/cert.pem" \
    -name "@identity@" -out "$_work/cert.p12" -passout "pass:$_pass"
  /usr/bin/security import "$_work/cert.p12" -k "@keychain@" -P "$_pass" -A -T /usr/bin/codesign
  /usr/bin/security add-trusted-cert -r trustRoot -p codeSign -k "@keychain@" "$_work/cert.pem"
  /bin/rm -rf "$_work"
fi
