# p12view

Visor mínimo de certificados PKCS#12 (`.p12` / `.pfx`) para el escritorio Linux: comprueba la contraseña y enseña qué hay dentro. Es un script de bash de unas 50 líneas sobre `openssl` y `zenity`, sin más dependencias.

Sirve para responder rápido a «¿cuál era este certificado?», «¿sigue vigente?» y «¿me acuerdo de la contraseña?» sin importarlo en ningún sitio.

```
Archivo:        /home/maria/Descargas/certificado.p12
Contraseña:     CORRECTA
Estado:         VIGENTE
Clave privada:  sí
Alias:          maria

Titular:        C = ES, CN = GARCÍA LÓPEZ MARÍA - 00000000T
Emisor:         C = ES, O = AC Prueba, CN = AC Raiz Prueba
Nº de serie:    6E095FF94A5456439AE09C341D551A47452F8D4F
Válido desde:   2026-12-29 08:47:50Z
Válido hasta:   2027-01-18 08:47:50Z
Huella SHA-256: 46:1C:43:37:BD:27:96:D0:25:00:BB:68:EC:8F:00:A9:FB:70:9F:6C:D8:F1:4C:73:19:62:4A:7F:11:A3:0C:1D

Certificados de la cadena incluidos:
  C = ES, O = AC Prueba, CN = AC Raiz Prueba

Estructura del archivo:
MAC: sha256, Iteration 2048
MAC length: 32, salt length: 8
PKCS7 Encrypted data: PBES2, PBKDF2, AES-256-CBC, Iteration 2048, PRF hmacWithSHA256
Certificate bag
Certificate bag
PKCS7 Data
Shrouded Keybag: PBES2, PBKDF2, AES-256-CBC, Iteration 2048, PRF hmacWithSHA256
```

(Ejemplo con un certificado de prueba inventado.)

## Requisitos

- `bash`
- OpenSSL 3 con el proveedor *legacy* (`legacy.so`), para poder abrir también los `.p12` antiguos cifrados con RC2/3DES
- `zenity`
- `make`, solo para instalarlo

Probado en Ubuntu 24.04 (OpenSSL 3.0, zenity 4) con KDE. En Debian/Ubuntu: `sudo apt install openssl zenity make`.

## Instalación

Clona el repositorio y, dentro de él:

```bash
make install
```

Instala el script en `~/.local/bin` y un lanzador «Visor de certificados P12» en el menú de aplicaciones, asociado a los archivos `.p12`/`.pfx`. No necesita permisos de administrador. Para instalarlo para todos los usuarios: `sudo make install PREFIX=/usr/local`.

Si `~/.local/bin` no existía antes, puede que tengas que cerrar sesión y volver a entrar para que la orden `p12view` esté en el `PATH`; el lanzador del menú funciona desde el primer momento.

Para quitarlo: `make uninstall` (o `sudo make uninstall PREFIX=/usr/local` si lo instalaste para todos).

## Uso

Desde el menú de aplicaciones, con «Abrir con» sobre un `.p12`, o desde la terminal:

```bash
p12view                      # pregunta qué archivo abrir
p12view certificado.p12
```

Si la contraseña es incorrecta lo dice y vuelve a preguntar; al cancelar, sale.

## Seguridad

- La contraseña no se guarda en ningún sitio. Se pasa a `openssl` por variable de entorno, no como argumento, así que no aparece en la lista de procesos.
- La clave privada nunca se escribe ni se muestra: solo se descifra hacia `/dev/null` para comprobar la contraseña.
- No usa la red.

## Pruebas

```bash
make test
```

Genera certificados de usar y tirar y ejecuta el script con un `zenity` simulado: contraseña correcta, incorrecta, vacía, cifrado antiguo, certificado caducado, archivo sin clave, sin MAC, etc.

## Limitaciones

- La interfaz está solo en español.
- Un certificado cuya validez todavía no ha empezado aparece como `VIGENTE` (la fecha de inicio sí se muestra).
- Abre un archivo cada vez.

## Licencia

[MIT](LICENSE)
