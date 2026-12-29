# p12view

A minimal PKCS#12 certificate viewer (`.p12` / `.pfx`) for the Linux desktop: it checks the password and shows what is inside. It is a bash script of about 50 lines on top of `openssl` and `zenity`, with no other dependencies.

It answers "which certificate is this?", "has it expired?" and "do I still remember the password?" without importing the file anywhere.

```
File:           /home/jane/Downloads/certificate.p12
Password:       CORRECT
Status:         NOT EXPIRED
Private key:    yes
Alias:          jane

Subject:        C = US, CN = Jane Doe
Issuer:         C = US, O = Example Test CA, CN = Example Test Root CA
Serial number:  13DE78021528DAA72F09BC80A9229DDE217C7080
Valid from:     2026-12-29 09:15:09Z
Valid until:    2027-12-29 09:15:09Z
SHA-256:        A4:A1:33:5E:B1:DA:39:75:64:76:12:3F:E8:06:96:3B:DE:B1:BA:AD:03:B6:74:DB:38:64:97:FB:AF:A7:E4:68

Chain certificates included:
  C = US, O = Example Test CA, CN = Example Test Root CA

File structure:
MAC: sha256, Iteration 2048
MAC length: 32, salt length: 8
PKCS7 Encrypted data: PBES2, PBKDF2, AES-256-CBC, Iteration 2048, PRF hmacWithSHA256
Certificate bag
Certificate bag
PKCS7 Data
Shrouded Keybag: PBES2, PBKDF2, AES-256-CBC, Iteration 2048, PRF hmacWithSHA256
```

(Sample output from a made-up test certificate.)

## Requirements

- `bash`
- OpenSSL 3 with the *legacy* provider (`legacy.so`), so that old `.p12` files encrypted with RC2/3DES can be opened too
- `zenity`
- `make`, only to install it

Tested on Ubuntu 24.04 (OpenSSL 3.0, zenity 4) with KDE. On Debian/Ubuntu: `sudo apt install openssl zenity make`.

## Installation

Clone the repository and, inside it:

```bash
make install
```

This installs the script into `~/.local/bin` and a "P12 Certificate Viewer" launcher in the applications menu, associated with `.p12`/`.pfx` files. No administrator rights are needed. To install it for all users: `sudo make install PREFIX=/usr/local`.

If `~/.local/bin` did not exist before, you may have to log out and back in for the `p12view` command to be in your `PATH`; the menu launcher works right away.

To remove it: `make uninstall` (or `sudo make uninstall PREFIX=/usr/local` if you installed it for all users).

## Usage

From the applications menu, with "Open with" on a `.p12` file, or from a terminal:

```bash
p12view                      # asks which file to open
p12view certificate.p12
```

If the password is wrong it says so and asks again; cancelling quits.

## Security

- The password is not stored anywhere. It is passed to `openssl` in an environment variable, not as an argument, so it does not show up in the process list.
- The private key is never written or displayed: it is only decrypted into `/dev/null` to check the password.
- It does not use the network.

## Tests

```bash
make test
```

This generates throwaway certificates and runs the script against a fake `zenity`: correct, wrong and empty password, legacy encryption, expired certificate, file without a key, file without a MAC, and so on.

## Limitations

- The interface is in English only.
- "NOT EXPIRED" only looks at the end date: the certificate chain and revocation are not checked, and a certificate whose validity has not started yet is also reported as "NOT EXPIRED" (the start date is shown).
- It opens one file at a time.

## License

[MIT](LICENSE)
