# Design decisions

## Terraform and Ansible

Terraform owns cloud resources: it tracks identity and dependencies in state and shows a plan before changing anything. Ansible owns what happens inside a machine: users, files, processes. Neither does the other's job here; there are no `local-exec` provisioners.

The cost is two tools and a handoff that 0.1 does not build. Candidates for it: a baked image (Packer running the role), user data running `ansible-pull`, or Ansible over SSM Session Manager.

## State

0.1 never applies, so there is no backend and no state. Before real use:

- S3 backend with versioning, encryption and native lock file (`use_lockfile = true`), in a bucket created outside this stack.
- One state per environment, preferably one AWS account per environment.
- Restrict state access: state can contain sensitive values.

## Modules

Modules are split by lifecycle and review boundary: network changes rarely, IAM needs its own review, the compute profile changes often. Each takes typed inputs, validates the dangerous ones and returns only what others consume. `stack/` is the single composition; profiles differ by data, not by code.

Alternative: community modules such as `terraform-aws-modules`. They cover far more cases, at the price of a large surface to review. Small local modules suit a catalog meant to be read.

## IAM

The role can be assumed only by EC2. It can list and read/write one prefix, and use one KMS key. It cannot delete objects. There are no managed policies and no wildcard actions.

Gaps: no permissions boundary; the KMS key uses the default account-wide key policy and the role statement has no `kms:ViaService` condition; no SSM access, so there is no administration path to an instance.

## Network

Two AZs, each with a public and a private subnet. Application instances belong in private subnets with no public IP. S3 is reached through a gateway endpoint. `dev` has no NAT and therefore no internet egress, including OS package updates. `prod` has one NAT gateway per AZ and allows outbound 443 to any address.

The edge security group is prepared for a load balancer that 0.1 does not create, so nothing is reachable from outside. Not included: flow logs, NACLs, endpoint policies, WAF.

## Alternatives considered

| Choice | Alternative | Why not, for now |
|---|---|---|
| Terraform | CloudFormation / CDK | `mock_provider` tests run fully offline once the provider is installed |
| Var-files | Workspaces or one folder per environment | Differences stay visible as data and diffable |
| `terraform test` | Terratest, LocalStack | Terratest usually applies real resources; LocalStack adds an emulator to trust |
| Static evidence in the UI | Running Terraform from the web | A web page that executes commands is a much larger attack surface |

## Risks

- Mocks can pass where AWS would fail (names, quotas, permissions).
- Demo data goes stale if `scripts/check.sh` is not run after a change.
- A bucket name must be globally unique; the placeholders must be replaced.
- `prod` egress on 443 is broad.
- KMS key deletion makes the data unreadable.

## Costs

Nothing is deployed, so the current cost is zero. If applied, approximate `us-east-1` list prices (written from general knowledge, check the AWS pricing pages):

| Item | Approximate | Profile |
|---|---|---|
| NAT gateway, two | USD 0.045/hour each plus data, about USD 65/month before traffic | prod |
| Public IPv4 on the NAT gateways | USD 0.005/hour each, about USD 7/month | prod |
| KMS key | USD 1/month plus requests | both |
| S3 storage and requests | usage based | both |
| EC2 and EBS | only if instances are launched from the template | both |
| VPC, security groups, IAM, S3 gateway endpoint, launch template | no charge | both |

## Evolution to ECS or EKS

Network, bucket and most of the IAM pattern carry over.

1. **ECS on Fargate** (suggested next): add an ALB in the public subnets using the edge group, an ECR repository, a task definition and service; change the trust principal to `ecs-tasks.amazonaws.com` and separate task and execution roles. Private tasks need NAT or interface endpoints for ECR and logs, which are billed. The Ansible role is replaced by a Dockerfile.
2. **EKS**: worth it when several teams need the Kubernetes API or its ecosystem. Adds a control plane fee (about USD 0.10/hour), upgrades, add-ons, IRSA or Pod Identity, and subnet sizing for pod addresses.
