# EKS on AWS — Terraform

Production-grade EKS, built **two ways** so you can compare them, across **three
environments** (`dev`, `qa`, `production`).

- **`modular/`** — DRY. One reusable module (`modules/eks-cluster`) wraps the
  community `terraform-aws-modules/vpc` + `eks` modules; each environment is a
  ~50-line module call.
- **`flat/`** — every VPC / IAM / EKS / KMS / SG resource written by hand, one
  full copy per environment (~350 lines each). Same result, no hidden modules.

Both produce the **same hardened cluster**.

## Layout

```
eks/
├── bootstrap/                    # run ONCE: creates S3 state bucket + lock table
├── modular/
│   ├── modules/eks-cluster/      # the reusable module
│   └── environments/{dev,qa,production}/
└── flat/
    └── {dev,qa,production}/
```

## Environment tiers

| | dev | qa | production |
|---|---|---|---|
| Instance type | t3.medium | t3.large | t3.large |
| Nodes (min/desired/max) | 1 / 1 / 2 | 2 / 2 / 3 | 2 / 2 / 4 |
| Disk / node | 50 GB | 80 GB | 100 GB |
| NAT gateways | 1 (shared) | 1 (shared) | 1 per AZ (HA) |
| API endpoint (443) | public, open | public, restricted | public, restricted |
| VPC CIDR | 10.10.0.0/16 | 10.20.0.0/16 | 10.0.0.0/16 |

## Hardening (applied to BOTH approaches)

- **RBAC** auth (`API_AND_CONFIG_MAP`), creator granted cluster-admin.
- **Private-subnet nodes**; egress-only via NAT, no inbound from internet.
- **API endpoint 443-only**, restricted to `allowed_cidrs` (qa/prod).
- **Kubernetes Secrets encrypted** with a dedicated, rotated **KMS** key.
- **Full control-plane logging** (api, audit, authenticator, controllerManager,
  scheduler) → CloudWatch.
- **VPC Flow Logs** → CloudWatch (90-day retention).
- **IMDSv2 required**, metadata hop limit 1 (containers can't steal node creds).
- **Encrypted gp3 root volumes**, detailed monitoring, rolling node updates (33%).
- **State**: **local by default** (`terraform.tfstate` in each env folder).
  Remote S3 (versioned + KMS-encrypted + private) with DynamoDB locking is
  available — run `bootstrap/`, then swap `backend "local"` for the S3 block.
- **Variable validation** on the module inputs (env name, CIDR, sizing).

## Usage

Requires Terraform **>= 1.9** and AWS credentials.

```bash
# State is LOCAL right now, so you can skip bootstrap/ and jump straight in.
# (bootstrap/ is only needed when you switch to remote S3 state.)

# 1. Pick an approach + environment.
cd eks/modular/environments/dev       # or eks/flat/dev, qa, production
terraform init
terraform plan
terraform apply

# 2. Point kubectl at the cluster (see the configure_kubectl output).
aws eks update-kubeconfig --region us-east-1 --name <cluster_name>
```

## ⚠️ Before qa / production apply

`allowed_cidrs` (flat) / `endpoint_public_access_cidrs` (modular) default to
`203.0.113.0/24` — an **RFC 5737 documentation placeholder**. Replace it with
your office / VPN egress IP(s), or nobody useful can reach the API:

- flat: `eks/flat/<env>/variables.tf`
- modular: `eks/modular/environments/<env>/main.tf`

## Not included (deliberate follow-ups)

- **AWS Load Balancer Controller** — infra is ready (IRSA + subnet tags), but the
  controller itself is a Helm install (needs the `helm`/`kubernetes` providers).
- **Route53 / external-dns** — noted as future work.
