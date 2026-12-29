#!/usr/bin/env bash
# Tests p12view with a fake zenity and throwaway certificates (the passwords here protect nothing).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir "$t/bin"
cat >"$t/bin/zenity" <<'EOF'
#!/usr/bin/env bash
echo "DIALOG: $*" >>"$T/out"
case " $* " in
  *" --password "*) [ -s "$T/pw" ] || exit 1; head -n1 "$T/pw"; sed -i 1d "$T/pw" ;;  # no passwords left = Cancel
  *" --text-info "*) cat >>"$T/out" ;;
esac
EOF
chmod +x "$t/bin/zenity"
export T=$t PATH="$t/bin:$PATH"

# Non-ASCII subject on purpose: names must be shown unescaped.
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$t/k.pem" -out "$t/c.pem" -days 30 \
  -utf8 -subj "/CN=José Pérez/O=Test" 2>/dev/null
openssl pkcs12 -export -in "$t/c.pem" -inkey "$t/k.pem" -name "my alias" -out "$t/modern.p12" -passout pass:good
openssl pkcs12 -export -legacy -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/legacy.p12" -passout pass:good
openssl pkcs12 -export -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/emptypw.p12" -passout pass:
openssl pkcs12 -export -nokeys -in "$t/c.pem" -out "$t/nokey.p12" -passout pass:good
openssl x509 -in "$t/c.pem" -signkey "$t/k.pem" -days -1 -out "$t/exp.pem" 2>/dev/null
openssl pkcs12 -export -in "$t/exp.pem" -inkey "$t/k.pem" -out "$t/expired.p12" -passout pass:good
openssl pkcs12 -export -nomac -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/nomac.p12" -passout pass:good
openssl pkcs12 -export -keypbe NONE -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/plainkey.p12" -passout pass:good
openssl pkcs12 -export -nocerts -inkey "$t/k.pem" -out "$t/keyonly.p12" -passout pass:good 2>/dev/null
cp "$t/modern.p12" "$t/-dash.p12"
echo "not a p12" >"$t/garbage.p12"

run() { printf '%s\n' "${@:2}" >"$t/pw"; : >"$t/out"; "$here/p12view" "$1" || true; }
has() { grep -q -- "$1" "$t/out" || { echo "FAIL: missing '$1' in:"; cat "$t/out"; exit 1; }; }
hasnt() { ! grep -q -- "$1" "$t/out" || { echo "FAIL: unexpected '$1' in:"; cat "$t/out"; exit 1; }; }

run "$t/modern.p12" good;      has CORRECT; has "José Pérez"; has "my alias"; has "NOT EXPIRED"; has "Private key:    yes"
run "$t/legacy.p12" good;      has CORRECT; has "José Pérez"            # old RC2/3DES encryption
run "$t/emptypw.p12" "";       has CORRECT                              # empty password
run "$t/nokey.p12" good;       has CORRECT; has "Private key:    no"; has "José Pérez"
run "$t/expired.p12" good;     has CORRECT; has "Status:         EXPIRED"
run "$t/modern.p12" bad good;  has "Wrong password"; has CORRECT        # retry
run "$t/modern.p12" bad;       has "Wrong password"; hasnt CORRECT      # wrong, then Cancel
run "$t/garbage.p12" x;        has "Cannot read"; hasnt CORRECT
run "$t/nomac.p12" bad good;   has "Wrong password"; has CORRECT        # without a MAC only the key gives a wrong password away
run "$t/nomac.p12" bad;        has "Wrong password"; hasnt CORRECT
run "$t/plainkey.p12" good;    has "Private key:    yes"
run "$t/keyonly.p12" good;     has "NO CERTIFICATES"; hasnt EXPIRED
(cd "$t" && run "-dash.p12" good); has "--title=-dash.p12"; has CORRECT  # file name starting with a dash
echo OK
