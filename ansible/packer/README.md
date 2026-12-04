# Packer — planpal base AMI

Bakes an Ubuntu 24.04 image with common tools + a bootstrap health listener
so EC2 launches skip repetitive apt installs and ALB health checks find a
listener before Ansible runs.

## Contents

- Ubuntu 24.04 (latest security patches)
- curl, unzip, git, jq, python3-boto3, acl
- AWS CLI v2
- Session Manager plugin
- Grafana Alloy (binary + systemd unit, disabled — Ansible role renders config then enables)
- systemd unit `bootstrap-health.service` (python http.server on :8080, enabled)

## Layout

    packer/
    ├── planpal-base.pkr.hcl        # Packer source + build config
    ├── ansible/
    │   ├── playbook.yml            # entry point
    │   └── roles/base/
    │       ├── tasks/main.yml      # all provisioning tasks
    │       └── files/
    │           └── bootstrap-health.service
    └── README.md

## Build locally

Requires:
- AWS credentials (SSO ok)
- Packer >= 1.10
- Ansible >= 2.14 (Packer invokes `ansible-playbook` locally)

Commands:

    packer init planpal-base.pkr.hcl
    packer build planpal-base.pkr.hcl

Optional: pass a custom name suffix (used by CI).

    packer build -var ami_name_suffix=ci-42 planpal-base.pkr.hcl

Build takes ~20 minutes. AMI appears in AWS console tagged
`Component=ami, BuiltBy=packer`.

## Verify built AMI

    aws ec2 describe-images --owners self \
      --filters "Name=name,Values=planpal-base-*" \
      --query 'Images[*].[ImageId,Name,CreationDate]' \
      --output table

## Cleanup old AMIs

Retention: keep last 4. Deregister older AMIs + their snapshots to avoid
storage cost.
