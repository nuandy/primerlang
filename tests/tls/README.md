# What the cases of `primer.tls` and `primer.https` use

- `cert.pem` and `key.pem`: a certificate for `localhost` that nobody has signed, and its private key.
  They are for the tests alone, and the key is public here: nothing may trust this certificate.
- `other.pem`: another certificate for `localhost`, which the server does not have.
- `served.primer`: a server that answers over TLS. How it ends an answer depends on the path that is
  asked for.

They were made with `openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 36500
-subj "/CN=localhost/O=Primer tests" -addext "subjectAltName=DNS:localhost"`.
