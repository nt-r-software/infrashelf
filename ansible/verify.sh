#!/usr/bin/env bash
# Runs inside the throwaway container started by scripts/test-ansible.sh.
set -euo pipefail
export ANSIBLE_CONFIG=/ansible/ansible.cfg ANSIBLE_NOCOLOR=1

play() {
  echo "### $1"
  shift
  ansible-playbook site.yml "$@" | tee /tmp/run.txt
}
assert_unchanged() { grep -Eq 'changed=0 +unreachable=0 +failed=0' /tmp/run.txt; }

play check_before_install --check
! id demoapp >/dev/null 2>&1

play first_run
play second_run
assert_unchanged

play check_after_install --check --diff
assert_unchanged

echo "### health"
python3 -c 'import urllib.request; print(urllib.request.urlopen("http://127.0.0.1:8080/health", timeout=5).read().decode())'

play config_change -e app_environment=prod
grep -Eq 'changed=[1-9]' /tmp/run.txt
play after_change -e app_environment=prod
assert_unchanged
echo "### health"
python3 -c 'import urllib.request; print(urllib.request.urlopen("http://127.0.0.1:8080/health", timeout=5).read().decode())'
echo "### result: ok"
