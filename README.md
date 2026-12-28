# InfraShelf 0.1

A catalog of reusable infrastructure for deploying applications: Terraform modules for AWS, one Ansible role, and a small read-only web viewer.

> Everything here is a **simulated plan**. Nothing has been applied to AWS, and the `dev` and `prod` profiles use fictional values.

![Desktop view](docs/screenshots/desktop.png)

<img src="docs/screenshots/mobile.png" alt="Mobile view" width="300">

## What is in the catalog

| Path | Provides |
|---|---|
| `terraform/modules/network` | VPC, public and private subnets per AZ, routes, S3 gateway endpoint, optional NAT, locked default security group |
| `terraform/modules/security-groups` | Edge group (443 from named CIDRs) and app group (from edge only; egress to S3, plus HTTPS when NAT is on) |
| `terraform/modules/encrypted-bucket` | Private S3 bucket, SSE-KMS with rotating key, versioning, TLS-only policy |
| `terraform/modules/app-iam` | EC2 role limited to one bucket prefix and its key |
| `terraform/modules/ec2-profile` | Example launch template (IMDSv2, encrypted disk, no public IP). Starts no instance |
| `terraform/stack` | Composition of the modules, `dev`/`prod` var-files, typed variables, outputs, tests |
| `ansible/roles/configure-app` | Service user, directories, config file and a health service |
| `ui/` | FastAPI viewer: profile selector, architecture, config diff, recorded test evidence |

## How it works

1. A profile (`environments/<name>.tfvars.json`) supplies every variable of the stack.
2. `terraform test` plans the stack and each module against `mock_provider "aws"`, so no credentials or AWS calls are involved.
3. The Ansible role is exercised in a disposable container: check mode, apply, apply again (must report `changed=0`), then a profile change.
4. `scripts/evidence.py` records the simulated plans and results in `ui/data/evidence.json`.
5. The UI reads that file and the var-files. It runs no commands and has no write endpoints.

Terraform and Ansible are independent in 0.1: the role is **not** wired to the launch template.

Reasoning, risks, costs and the ECS/EKS path are in [Design decisions](docs/design-decisions.md).

## Reproduce

Requirements: Terraform 1.17.3, Docker (for Ansible), Python 3.11+ (for the UI). `terraform init` downloads AWS provider 6.75.0; building the test image downloads `ansible-core`. No AWS account is needed.

Run all checks and refresh the demo data:

```bash
./scripts/check.sh
```

Run only the Terraform tests:

```bash
cd terraform/stack
terraform init -backend=false
terraform test -var-file=environments/dev.tfvars.json -filter=tests/dev.tftest.hcl
terraform test -var-file=environments/prod.tfvars.json -filter=tests/prod.tftest.hcl
terraform test -var-file=environments/dev.tfvars.json -filter=tests/guards.tftest.hcl
```

Run only the Ansible container test:

```bash
./scripts/test-ansible.sh
```

Start the UI at <http://127.0.0.1:8000>:

```bash
python3 -m venv .venv
. .venv/bin/activate
pip install -r ui/requirements.txt
uvicorn app:app --app-dir ui --host 127.0.0.1 --port 8000
```

The UI has no authentication. Keep it bound to localhost.

## Safety

- Do not run `terraform apply`. The provider only accepts the placeholder account `000000000000`, so a real account is refused until someone changes that on purpose.
- The playbook refuses to run outside a container.
- The optional GitHub Actions workflow is manual (`workflow_dispatch`) and has not been run.

## Not verified

- No real AWS plan or apply: IAM policies, service limits and resource behaviour are untested against AWS.
- The mock provider checks configuration shape, not what AWS would accept.
- The service role covers containers without an init system; there is no systemd unit.
- `.terraform.lock.hcl` is not committed. Generate and commit it with `terraform providers lock` for your platforms before real use.

## License

[MIT](LICENSE)
