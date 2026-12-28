#!/usr/bin/env bash
# fmt, validate, mocked tests and (if Docker is available) the Ansible run.
# Never runs apply against AWS and needs no AWS credentials.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${root:?}/.build"
mkdir -p "$out"
rm -f "${out:?}"/*.jsonl "${out:?}/ansible.log"
export CHECKPOINT_DISABLE=1

terraform -chdir="$root/terraform" fmt -check -recursive
stack="$root/terraform/stack"
terraform -chdir="$stack" init -backend=false -input=false >/dev/null
terraform -chdir="$stack" validate

run_tests() { # <profile> <test file>
  terraform -chdir="$stack" test -json -verbose \
    -var-file="environments/$1.tfvars.json" -filter="tests/$2.tftest.hcl" >"$out/$2.jsonl" ||
    { echo "terraform test failed: $2 (see .build/$2.jsonl)" >&2; exit 1; }
  echo "terraform test $2: passed"
}
run_tests dev dev
run_tests prod prod
run_tests dev guards

if docker info >/dev/null 2>&1; then
  "$root/scripts/test-ansible.sh" >"$out/ansible.log" 2>&1 || { cat "$out/ansible.log"; exit 1; }
  echo "ansible container run: passed"
else
  echo "ansible container run: SKIPPED (Docker not available)"
fi

python3 "$root/scripts/evidence.py"
