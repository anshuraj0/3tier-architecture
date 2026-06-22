# Architecture Description — anshu DEV Environment

## Overview

The DEV environment is a multi-tier AWS architecture designed for a small, fully remote team of 6-7 developers. It hosts a web frontend, a FastAPI backend, and a PostgreSQL database — all within a single VPC, with all backend traffic kept private and developer access provided through a managed VPN.

---

## Network Layout

```
Region: eu-west-2 (London)
VPC: 10.0.0.0/16

┌─────────────────────────────────────────────────────────────────────┐
│  VPC  10.0.0.0/16                                                   │
│                                                                     │
│  ┌──────────────────────┐   ┌──────────────────────┐               │
│  │  Public Subnet       │   │  Public Subnet       │               │
│  │  eu-west-2a          │   │  eu-west-2b          │               │
│  │  10.0.1.0/24         │   │  10.0.2.0/24         │               │
│  │                      │   │                      │               │
│  │  [NAT Gateway]       │   │                      │               │
│  └──────────────────────┘   └──────────────────────┘               │
│                                                                     │
│  ┌──────────────────────┐   ┌──────────────────────┐               │
│  │  Private Subnet      │   │  Private Subnet      │               │
│  │  eu-west-2a          │   │  eu-west-2b          │               │
│  │  10.0.10.0/24        │   │  10.0.11.0/24        │               │
│  │                      │   │                      │               │
│  │  [Internal ALB]      │   │  [Internal ALB]      │               │
│  │  [ECS Fargate Task]  │   │                      │               │
│  │  [VPN Association]   │   │  [VPN Association]   │               │
│  └──────────────────────┘   └──────────────────────┘               │
│                                                                     │
│  ┌──────────────────────┐   ┌──────────────────────┐               │
│  │  Data Subnet         │   │  Data Subnet         │               │
│  │  eu-west-2a          │   │  eu-west-2b          │               │
│  │  10.0.20.0/24        │   │  10.0.21.0/24        │               │
│  │                      │   │                      │               │
│  │  [RDS PostgreSQL]    │   │  (standby — PROD)    │               │
│  └──────────────────────┘   └──────────────────────┘               │
└─────────────────────────────────────────────────────────────────────┘
```

**Three subnet tiers:**

| Tier | CIDRs | What runs here |
|------|-------|----------------|
| Public | 10.0.1.0/24, 10.0.2.0/24 | NAT Gateway, VPN endpoint associations |
| Private (application) | 10.0.10.0/24, 10.0.11.0/24 | ECS Fargate tasks, internal ALB |
| Data | 10.0.20.0/24, 10.0.21.0/24 | RDS PostgreSQL |

---

## Traffic Flows

### 1. External User → Frontend

```
User (internet)
    │  HTTPS
    ▼
CloudFront (PriceClass_100, default cert)
    │  HTTPS + OAC signed request
    ▼
S3 Bucket (private, blocked public access)
    │
    └─ Returns index.html / static assets
```

The S3 bucket has no public endpoint. CloudFront is the only allowed origin via Origin Access Control (OAC). The bucket policy explicitly denies any request not signed by the CloudFront distribution.

---

### 2. Frontend → Backend API

```
Browser (developer connected via VPN)
    │  HTTP  →  api.internal.anshu.local  (Route53 private zone)
    ▼
Internal ALB  (private subnet, internal=true)
    │  HTTP port 8000
    ▼
ECS Fargate Task  (private subnet, no public IP)
    │
    └─ FastAPI app running on port 8000
```

The internal ALB DNS name resolves only within the VPC. External users cannot reach it. The Route53 private hosted zone `internal.anshu.local` provides human-readable names for internal services.

---

### 3. Backend → Database

```
ECS Fargate Task
    │  PostgreSQL port 5432
    │  (egress rule: data subnet CIDRs only)
    ▼
RDS PostgreSQL  (data subnet, publicly_accessible=false)
```

The RDS security group accepts connections only from the ECS task security group. No other source can connect to port 5432. The database has no public endpoint.

---

### 4. Developer Remote Access

```
Developer laptop  (anywhere)
    │  UDP 443  (OpenVPN protocol)
    ▼
AWS Client VPN Endpoint  (mutual TLS)
    │  Assigns IP from 10.100.0.0/22
    │  Split tunnel: only VPC traffic goes through VPN
    │  DNS: 10.0.0.2 (VPC resolver)
    ▼
Private subnets  →  internal ALB, RDS, internal tools
```

Once connected, the developer gets a VPC-range IP and can resolve `*.internal.anshu.local`. The VPN uses split tunnel so only VPC-destined traffic routes through it — normal internet browsing is unaffected.

---

### 5. ECS → AWS Services (ECR, CloudWatch)

```
ECS Fargate Task
    │  HTTPS port 443  (egress to 0.0.0.0/0)
    ▼
NAT Gateway  (public subnet)
    │
    ▼
Internet  →  ECR (pull images), CloudWatch (push logs)
```

ECS tasks have no public IP. They reach ECR and CloudWatch via the NAT Gateway. A future improvement would replace this with VPC endpoints to remove the NAT dependency.

---

## Security Groups

| Security Group | Ingress | Egress |
|----------------|---------|--------|
| `anshu-dev-sg-alb` | TCP 80 from VPC CIDR (10.0.0.0/16) | TCP 8000 to ECS tasks SG |
| `anshu-dev-sg-ecs` | TCP 8000 from ALB SG only | TCP 443 to 0.0.0.0/0 (ECR/CW), TCP 5432 to data subnets |
| `anshu-dev-sg-rds` | TCP 5432 from ECS tasks SG only | None |
| `anshu-dev-sg-vpn` | (managed by Client VPN) | TCP 80/443 + UDP 53 to VPC CIDR |

---

## IAM Design

Two separate IAM roles per ECS service following least-privilege:

| Role | Purpose | Permissions |
|------|---------|-------------|
| Task Execution Role | Used by ECS control plane | Pull images from ECR, write logs to CloudWatch |
| Task Role | Used by the running container | SSM messages (ECS Exec for debugging) |

The application process itself runs with the task role — it never gets permissions to pull its own image or write to CloudWatch directly.

---

## Remote State

Terraform state is stored remotely to support team collaboration and prevent state conflicts:

| Resource | Details |
|----------|---------|
| S3 bucket | `anshu-eu-west-2-terraform-state` (versioned, AES256 encrypted) |
| DynamoDB table | `anshu-terraform-locks` (PAY_PER_REQUEST) |
| State key | `dev/terraform.tfstate` |

Each environment has its own state key. Bootstrap resources are in `terraform/bootstrap/` and are applied once per account.

---

## Module Structure

```
terraform/
├── bootstrap/              # S3 state bucket + DynamoDB lock table
├── modules/
│   ├── networking/         # VPC, subnets, IGW, NAT, route tables
│   ├── frontend/           # S3 bucket, CloudFront distribution, OAC
│   ├── backend_service/    # ECR, ECS cluster/service/task, ALB, SGs, IAM
│   ├── database/           # RDS instance, subnet group, parameter group, SG
│   ├── vpn/                # Client VPN endpoint, associations, auth rules
│   └── dns/                # Route53 private zone, A + CNAME records
└── environments/
    ├── dev/                # DEV environment root module
    └── prototype/          # Isolated prototyping environment
```

Each module is self-contained with its own `variables.tf`, `outputs.tf`, and `locals.tf`. Environments compose modules — they contain no resource definitions themselves.
