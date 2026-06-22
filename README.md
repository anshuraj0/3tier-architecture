# Cloud Infrastructure

Cloud Platform Engineer take-home task — DEV environment on AWS using Terraform.

---

## Table of Contents

1. [Cloud Provider Choice](#1-cloud-provider-choice)
2. [Frontend Hosting Decision](#2-frontend-hosting-decision)
3. [FastAPI Backend Hosting Decision](#3-fastapi-backend-hosting-decision)
4. [Backend API Privacy](#4-backend-api-privacy)
5. [VPN Access for Developers and Internal Tools](#5-vpn-access-for-developers-and-internal-tools)
6. [Prototyping Environment](#6-prototyping-environment)
7. [Cost Optimisation](#7-cost-optimisation)
8. [Deployment Instructions](#8-deployment-instructions)
9. [Live Prototype Scope](#9-live-prototype-scope)
10. [Future Improvements](#10-future-improvements)
11. [Scaling to QA and PROD](#11-scaling-to-qa-and-prod)
12. [Security Notes](#12-security-notes)

---

## 1. Cloud Provider Choice

**AWS** was chosen for the following reasons:

- Strongest personal depth across networking, containers, and managed databases
- ECS Fargate removes EC2 cluster management entirely — right fit for a small team
- AWS Client VPN is a managed, certificate-based solution that handles 6-7 concurrent remote users cleanly
- Free tier coverage is broad: RDS db.t4g.micro, ALB, S3, and CloudFront all qualify within 12 months

---

## 2. Frontend Hosting Decision

**S3 + CloudFront (Origin Access Control)**

Options considered:

| Option | Reason rejected |
|--------|----------------|
| ECS Fargate (serve static files from container) | Unnecessary compute cost for static assets |
| EC2 with Nginx | Requires OS patching, not serverless |
| **S3 + CloudFront** | Chosen — zero compute, global CDN, free tier eligible |

The S3 bucket has all public access blocked. CloudFront is the only allowed origin via OAC (Origin Access Control, the modern replacement for OAI). The bucket policy explicitly denies any request not signed by the CloudFront distribution.

SPA routing is handled by mapping 403/404 errors back to `index.html` with a 200 response — standard pattern for React/Vue apps.

---

## 3. FastAPI Backend Hosting Decision

**ECS Fargate behind an internal Application Load Balancer**

Options considered:

| Option | Reason rejected |
|--------|----------------|
| EC2 | Requires OS management, patching, SSH access |
| Lambda | Cold starts unsuitable for an API; less predictable for long-running connections |
| App Runner | Less control over VPC placement and networking |
| **ECS Fargate** | Chosen — serverless containers, full VPC placement control, no EC2 to manage |

Task sizing for DEV: 0.25 vCPU / 512 MB — minimum Fargate size, keeps cost low. The task runs in the **private subnet** and is never reachable from the public internet.

---

## 4. Backend API Privacy

The FastAPI endpoints are kept off the public internet through layered controls:

1. **ECS tasks run in private subnets** — no route to the internet gateway, no public IP assigned (`assign_public_ip = false`)
2. **Internal ALB** — `internal = true`, which means the load balancer is only resolvable within the VPC. It has no public DNS entry accessible from outside
3. **Security group on ECS tasks** — ingress allowed only from the ALB security group on port 8000. No other source can reach the tasks
4. **Private DNS** — `api.internal.anshu.local` resolves only within the VPC via Route53 private hosted zone. The name does not exist in public DNS

A developer connecting via VPN gets a VPC IP and can resolve `api.internal.anshu.local` — exactly as if they were sitting in the office. Without VPN, the name does not resolve and the ALB is not reachable.

---

## 5. VPN Access for Developers and Internal Tools

**AWS Client VPN with mutual TLS authentication**

Options considered:

| Option | Reason rejected |
|--------|----------------|
| Bastion host (EC2 jump box) | Single point of failure; requires SSH key management; doesn't support concurrent team access cleanly |
| SSM Session Manager | Good for ops access but not for general developer browsing of internal services |
| **AWS Client VPN** | Chosen — fully managed, supports 6-7 concurrent connections, mutual TLS means no passwords |

**Same VPN for both developer access and internal tools** — there is no justification for a second VPN endpoint for a 6-7 person team. All internal tools (admin panels, internal APIs, dashboards) are hosted in the private subnet and become accessible the moment the developer connects to the VPN. Split tunnel is enabled so only VPC-bound traffic goes through the VPN; normal internet traffic uses the developer's local connection, keeping latency low.

DNS is set to the VPC resolver (`10.0.0.2`) so that private Route53 records (`*.internal.anshu.local`) resolve correctly for connected clients.

---

## 6. Prototyping Environment

Located at `terraform/environments/prototype/`.

**What it shares with DEV:**
- Same module structure (`networking`, `frontend`, `backend_service`, `database`, `dns`)
- Same Terraform remote state backend (separate key: `prototype/terraform.tfstate`)
- Same variable interface — swap values, not code

**What is different / kept separate:**
- Single AZ only (no HA) — prototype work does not need redundancy
- No VPN — prototype is for solo experimentation, not team access
- Smaller instance sizes
- `single_nat_gateway = true` (same as dev, but explicit)

**Guardrails:** The prototype state is completely isolated from DEV state. Destroying the prototype environment has zero impact on DEV. There are no shared resources between the two environments.

---

## 7. Cost Optimisation

### Choices that directly reduced spend

| Decision | Saving |
|----------|--------|
| Single NAT Gateway in DEV (not one per AZ) | ~$33/month saved vs. 2 NAT GWs |
| ECS Fargate 0.25 vCPU / 512 MB | Minimum viable task size |
| RDS `db.t4g.micro`, single-AZ, no read replica | Free tier eligible; Multi-AZ only in PROD |
| CloudFront `PriceClass_100` (US/EU/Israel only) | Limits edge locations to cheapest tier |
| No NAT Gateway in data subnets | RDS has no outbound internet requirement |
| S3 + CloudFront for frontend instead of compute | Zero compute cost for static assets |

### Cost visibility

All resources are tagged with:
```
project     = "anshu"
env         = "dev" | "prototype" | "qa" | "prod"
managed_by  = "terraform"
owner       = "platform-team"
```

These tags enable per-environment cost breakdowns in AWS Cost Explorer with zero additional tooling.

### Budgets and alerts

An AWS Budget should be created per environment with an SNS alert at 80% of the monthly threshold:

| Environment | Monthly budget | Alert threshold |
|-------------|---------------|-----------------|
| DEV | $150 | $120 |
| QA | $200 | $160 |
| PROD | $400 | $320 |

The alert fires an email to the platform team via SNS. This catches runaway costs (e.g. forgotten NAT Gateway, large data transfer spike) before the end of the billing cycle. Budget resources would be added to the environment root module as `aws_budgets_budget` + `aws_sns_topic` in a future iteration.

### Cost by environment (estimated monthly)

| Component | DEV | QA | PROD |
|-----------|-----|----|------|
| NAT Gateway | $33 (×1) | $33 (×1) | $66 (×2, one per AZ) |
| ECS Fargate | ~$9 | ~$18 (2 tasks) | ~$36+ (auto-scaled) |
| RDS | Free tier / ~$15 | db.t3.small ~$30 | db.t3.medium + Multi-AZ ~$120 |
| ALB | Free tier | ~$18 | ~$18 |
| Client VPN | ~$72/endpoint | ~$72 | ~$72 |
| CloudFront + S3 | Free tier | ~$5 | ~$10+ |

---

## 8. Deployment Instructions

### Prerequisites

- Terraform >= 1.5
- AWS CLI configured, or export credentials as environment variables
- Docker (to build and push the backend image)

### Bootstrap remote state (first time only)

```bash
cd terraform/bootstrap
terraform init
terraform apply
```

This creates the S3 state bucket and DynamoDB lock table. Run once per AWS account.

### Generate VPN certificates (first time only)

Before the first `terraform apply`, generate and import the VPN certificates into ACM:

```bash
chmod +x scripts/generate-vpn-certs.sh
./scripts/generate-vpn-certs.sh
```

The script will print two ARNs — copy them into `terraform/environments/dev/terraform.tfvars`:

```hcl
vpn_server_certificate_arn      = "arn:aws:acm:eu-west-2:..."
vpn_client_root_certificate_arn = "arn:aws:acm:eu-west-2:..."
```

The generated private keys are written to `vpn-certs/` which is git-ignored. Do not commit them.

### Deploy DEV environment

```bash
cd terraform/environments/dev
terraform init
terraform apply
```

### Push backend image to ECR

```bash
# Authenticate
aws ecr get-login-password --region eu-west-2 \
  | docker login --username AWS --password-stdin \
    235951409497.dkr.ecr.eu-west-2.amazonaws.com

# Build and push
docker build -t anshu-dev-api app/backend/
docker tag anshu-dev-api:latest \
  235951409497.dkr.ecr.eu-west-2.amazonaws.com/anshu-dev-api:latest
docker push \
  235951409497.dkr.ecr.eu-west-2.amazonaws.com/anshu-dev-api:latest
```

ECS will pull the new image automatically on the next task replacement.

### Upload frontend to S3

```bash
aws s3 cp app/frontend/index.html s3://anshu-dev-frontend-235951409497/
```

Frontend is served via CloudFront at the `cloudfront_domain` output value.

### Destroy (to stop incurring costs)

```bash
cd terraform/environments/dev
terraform destroy
```

---

## 9. Live Prototype Scope

### What was deployed

- VPC (`10.0.0.0/16`) with 6 subnets across 2 AZs (public, private, data)
- Internet Gateway + single NAT Gateway
- S3 bucket + CloudFront distribution (OAC)
- ECR repository + ECS cluster + Fargate task definition + internal ALB
- RDS PostgreSQL 15 (`db.t4g.micro`, encrypted, private)
- AWS Client VPN (mutual TLS, split tunnel)
- Route53 private hosted zone (`internal.anshu.local`)
- All security groups with least-privilege rules
- IAM roles (task execution role + task role)
- CloudWatch log groups

### What was left out and why

| Item | Reason |
|------|--------|
| Custom domain / ACM certificate | Requires owning a domain — not needed to prove the architecture |
| HTTPS on internal ALB | Internal traffic; HTTPS termination at CloudFront for public traffic is sufficient for DEV |
| ECS auto-scaling | Not appropriate for DEV — fixed `desired_count = 1` keeps costs predictable |
| Multi-AZ RDS | DEV does not need HA; enabled in PROD |
| CloudWatch alarms / SNS | Monitoring overhead not required by the task |
| Secrets Manager for DB password | Password is in Terraform state (encrypted S3); Secrets Manager adds cost. Would be added in PROD |

### VPN connectivity proof

Two screenshots in `screenshots/` demonstrate that the API privacy controls work end-to-end:

- **VPN disconnected** — the frontend loads from CloudFront but shows `Unreachable` for the API. `api.internal.anshu.local` does not resolve outside the VPC.
- **VPN connected** — the frontend shows `API Health: OK, env: dev` and lists items returned by the FastAPI backend. The private Route53 record resolves and the internal ALB is reachable.

The `app/` folder contains the dummy frontend (`app/frontend/index.html`) and FastAPI backend (`app/backend/`) used to prove this flow.

### Resources confirmed destroyed after screenshot capture

All resources deployed for the live prototype have been torn down with `terraform destroy` to stay within free tier limits.

---

## 10. Future Improvements

- **HTTPS on the internal ALB** — add ACM private CA or use AWS-issued cert for end-to-end TLS inside the VPC
- **Secrets Manager** for DB credentials — rotate automatically, inject into ECS as environment variables
- **ECS auto-scaling** — Application Auto Scaling with target tracking on CPU (target 60%) for QA and PROD
- **ECR lifecycle policy** — retain only last 5 images to prevent registry bloat
- **VPN certificate rotation** — automate with ACM Private CA rather than self-signed certs
- **WAF on CloudFront** — rate limiting and geo-blocking for public-facing frontend in PROD
- **RDS read replica** — add in PROD for read-heavy workloads
- **GitHub Actions CI/CD** — build Docker image on push, push to ECR, trigger ECS rolling deployment

---

## 11. Scaling to QA and PROD

The module structure is designed to make environment promotion a variable change, not a code change.

To add QA:

```bash
cp -r terraform/environments/dev terraform/environments/qa
# Edit qa/terraform.tfvars:
#   env = "qa"
#   instance_class = "db.t3.small"
#   desired_count = 2
#   multi_az = false
```

PROD differences:
- `multi_az = true` on RDS
- Two NAT Gateways (one per AZ) for true HA
- `desired_count = 2` minimum on ECS
- ECS Application Auto Scaling enabled
- Deletion protection on RDS
- Longer log retention (90 days)
- WAF on CloudFront

---

## 12. Security Notes

Issues flagged for a team new to cloud infrastructure:

1. **Default VPC** — AWS creates a default VPC in every region with permissive rules. Delete it or ensure no resources are accidentally launched into it.

2. **IAM least privilege** — The ECS task execution role uses the AWS-managed `AmazonECSTaskExecutionRolePolicy`. In PROD, scope it down to only the specific ECR repo and CloudWatch log group.

3. **RDS password in Terraform state** — The generated password lives in the S3 state file (server-side encrypted). For PROD, move to Secrets Manager and remove the password from state.

4. **Self-signed VPN certificates** — Acceptable for DEV. For PROD, use ACM Private CA to issue and rotate certificates automatically.

5. **S3 bucket versioning** — Enabled on the frontend bucket. Set a lifecycle rule to expire old versions after 30 days to prevent unbounded storage growth.

6. **Security group egress** — ECS tasks allow HTTPS egress to `0.0.0.0/0` to reach ECR and CloudWatch. In a higher-security environment, replace with VPC endpoints for ECR and CloudWatch to remove the NAT Gateway dependency entirely.

