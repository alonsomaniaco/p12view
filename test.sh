#!/usr/bin/env bash
# Prueba p12view con un zenity falso y certificados de usar y tirar (las contraseñas de aquí no protegen nada).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir "$t/bin"
cat >"$t/bin/zenity" <<'EOF'
#!/usr/bin/env bash
echo "DIALOGO: $*" >>"$T/out"
case " $* " in
  *" --password "*) [ -s "$T/pw" ] || exit 1; head -n1 "$T/pw"; sed -i 1d "$T/pw" ;;  # sin más contraseñas = Cancelar
  *" --text-info "*) cat >>"$T/out" ;;
esac
EOF
chmod +x "$t/bin/zenity"
export T=$t PATH="$t/bin:$PATH"

openssl req -x509 -newkey rsa:2048 -nodes -keyout "$t/k.pem" -out "$t/c.pem" -days 30 \
  -utf8 -subj "/CN=José Pérez/O=Prueba" 2>/dev/null
openssl pkcs12 -export -in "$t/c.pem" -inkey "$t/k.pem" -name "mi alias" -out "$t/nuevo.p12" -passout pass:buena
openssl pkcs12 -export -legacy -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/viejo.p12" -passout pass:buena
openssl pkcs12 -export -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/vacia.p12" -passout pass:
openssl pkcs12 -export -nokeys -in "$t/c.pem" -out "$t/sinclave.p12" -passout pass:buena
openssl x509 -in "$t/c.pem" -signkey "$t/k.pem" -days -1 -out "$t/exp.pem" 2>/dev/null
openssl pkcs12 -export -in "$t/exp.pem" -inkey "$t/k.pem" -out "$t/caducado.p12" -passout pass:buena
openssl pkcs12 -export -nomac -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/sinmac.p12" -passout pass:buena
openssl pkcs12 -export -keypbe NONE -in "$t/c.pem" -inkey "$t/k.pem" -out "$t/clavesincifrar.p12" -passout pass:buena
openssl pkcs12 -export -nocerts -inkey "$t/k.pem" -out "$t/soloclave.p12" -passout pass:buena 2>/dev/null
cp "$t/nuevo.p12" "$t/-raro.p12"
echo "no soy un p12" >"$t/basura.p12"

run() { printf '%s\n' "${@:2}" >"$t/pw"; : >"$t/out"; "$here/p12view" "$1" || true; }
has() { grep -q -- "$1" "$t/out" || { echo "FALLA: falta '$1' en:"; cat "$t/out"; exit 1; }; }
hasnt() { ! grep -q -- "$1" "$t/out" || { echo "FALLA: sobra '$1' en:"; cat "$t/out"; exit 1; }; }

run "$t/nuevo.p12" buena;       has CORRECTA; has "José Pérez"; has "mi alias"; has VIGENTE; has "Clave privada:  sí"
run "$t/viejo.p12" buena;       has CORRECTA; has "José Pérez"          # cifrado antiguo RC2/3DES
run "$t/vacia.p12" "";          has CORRECTA                            # contraseña vacía
run "$t/sinclave.p12" buena;    has CORRECTA; has "Clave privada:  no"; has "José Pérez"
run "$t/caducado.p12" buena;    has CORRECTA; has CADUCADO
run "$t/nuevo.p12" mala buena;  has incorrecta; has CORRECTA            # reintento
run "$t/nuevo.p12" mala;        has incorrecta; hasnt CORRECTA          # mala y luego Cancelar
run "$t/basura.p12" x;          has "No se puede leer"; hasnt CORRECTA
run "$t/sinmac.p12" mala buena; has incorrecta; has CORRECTA            # sin MAC solo la clave delata la contraseña
run "$t/sinmac.p12" mala;       has incorrecta; hasnt CORRECTA
run "$t/clavesincifrar.p12" buena; has "Clave privada:  sí"
run "$t/soloclave.p12" buena;   has "SIN CERTIFICADOS"; hasnt CADUCADO
(cd "$t" && run "-raro.p12" buena); has "--title=-raro.p12"; has CORRECTA  # nombre que empieza por guion
echo OK
