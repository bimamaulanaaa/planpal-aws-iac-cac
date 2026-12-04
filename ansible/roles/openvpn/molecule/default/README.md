# Molecule tests — openvpn

## Run locally

```bash
cd roles/openvpn
molecule test
```

## Steps executed by `molecule test`

1. `dependency` — installs collections from `../../../../requirements.yml`
2. `syntax` — ansible-playbook --syntax-check
3. `create` — spawn Ubuntu 24.04 container (systemd-enabled)
4. `converge` — apply role
5. `idempotence` — re-apply, must be no changes
6. `verify` — assertions in `verify.yml`
7. `cleanup` — remove `/tmp/molecule-openvpn-clients`
8. `destroy` — teardown container

## What verify.yml checks

- `openvpn` + `easy-rsa` packages installed
- `/etc/openvpn/server` present
- easy-rsa PKI generated (CA + issued client certs)
- `.ovpn` files fetched to control host

## Env overrides

`openvpn_clients` is overridden to `[test-client-a, test-client-b]` in `molecule.yml`
so PKI generation is bounded in-CI.
