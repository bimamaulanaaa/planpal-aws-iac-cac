# Molecule tests — sonarqube

## Run locally

```bash
cd roles/sonarqube
molecule test
```

## Notes

- Verify assertions guarded by `sonarqube_skip_*_check` vars so the harness
  scaffolds cleanly even when tasks are still being written. Flip the guards
  off (set the var to `false`) once the role installs Java / Postgres / etc.
- Secrets Manager fetch is skipped by setting `sonarqube_skip_secrets_manager: true`.
  A fake password `sonarqube_db_password` is injected so template rendering works.
- Image `geerlingguy/docker-ubuntu2404-ansible` is required (has systemd).

## What verify.yml checks (when guards disabled)

- Java 17 package installed
- postgresql-16 installed
- `/opt/sonarqube` install dir present
- `sonar.properties` rendered
- `nginx` installed (reverse proxy)
