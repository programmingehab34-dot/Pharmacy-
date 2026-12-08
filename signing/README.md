# Demo release signing key

`alola-release.p12` is the fixed signing key used by the GitHub Actions release
build. It is a self-signed RSA-2048 key with the alias `alola` and the password
`alola123`. It is committed only so every build is signed with the same key and
users can update the app without uninstalling it.

This key is **not** suitable for Google Play publishing. For a store release,
generate a private keystore and keep it outside the repository.
