#!/bin/sh
set -eu

. ./scripts/ci/logging.sh

ci_context
export DEBIAN_FRONTEND=noninteractive

ci_section "Install operating system packages"
ci_versions apt-get curl unzip python pip
ci_run apt-get update
ci_run apt-get install -y --no-install-recommends git curl unzip ca-certificates

ci_section "Install AWS CLI"
ci_run curl -fL --show-error --progress-bar -o /tmp/awscli.zip https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip
ci_run unzip /tmp/awscli.zip -d /tmp
ci_run /tmp/aws/install
ci_run rm -rf /tmp/awscli.zip /tmp/aws

ci_section "Install AWS SSM Session Manager plugin"
ci_run curl -fL --show-error --progress-bar -o /tmp/ssm.deb https://s3.amazonaws.com/session-manager-downloads/plugin/latest/ubuntu_64bit/session-manager-plugin.deb
if dpkg -i /tmp/ssm.deb; then
  ci_note "Session Manager plugin installed with dpkg"
else
  ci_note "dpkg requested dependency repair; running apt-get install -fy"
  ci_run apt-get install -fy
fi

ci_section "Install Python and Ansible dependencies"
ci_run env PIP_ROOT_USER_ACTION=ignore PIP_DISABLE_PIP_VERSION_CHECK=1 pip install --progress-bar on -r requirements.txt
ci_versions aws ansible ansible-playbook ansible-galaxy
ci_run ansible-galaxy collection install -vvv -r requirements.yml

export ANSIBLE_CONFIG="$(pwd)/ansible.cfg"
export ANSIBLE_ROLES_PATH="$(pwd)/roles"
export AWS_REGION="${AWS_REGION:-ap-southeast-3}"
printf 'ANSIBLE_CONFIG=%s\n' "$ANSIBLE_CONFIG"
printf 'ANSIBLE_ROLES_PATH=%s\n' "$ANSIBLE_ROLES_PATH"
printf 'AWS_REGION=%s\n' "$AWS_REGION"
