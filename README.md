# Terraform on AWS: Network (v1.0) + Compute and Storage Update (v1.1)

## Project Objective
- **v1.0:** create a basic AWS network with Terraform (VPC, subnets, routing, security group).
- **v1.1:** safely **update** that existing infrastructure: add an **EC2 web server**, an attached **EBS data disk** and an **encrypted, versioned S3 bucket**, and update the security group – verified with `terraform plan` to cause **zero unintended destructions**.

Region: **ap-south-1 (Mumbai)**.

## Architecture (v1.1)

```
                                   Internet
                                      │  HTTP 80 / HTTPS 443
                             ┌────────┴────────┐
                             │ Internet Gateway│
                             └────────┬────────┘
 VPC 10.0.0.0/16                      │                        S3 bucket (outside the VPC)
 ┌────────────────────────────────────┼───────────────────┐    ┌──────────────────────────┐
 │  ap-south-1a                       │      ap-south-1b   │    │ terraform-vpc-dev-xxxx   │
 │  ┌──────────────────────────────┐  │  ┌──────────────┐  │    │ • versioning: Enabled    │
 │  │ Public subnet 10.0.1.0/24    │◄─┘  │ Public subnet│  │    │ • encryption: SSE-S3     │
 │  │  EC2 web server (t3.micro)   │     │ 10.0.2.0/24  │  │    │ • public access: blocked │
 │  │  Apache · sg: web-sg         │     └──────────────┘  │    │ • welcome.txt            │
 │  │  root 8 GiB + data 1 GiB EBS │                       │    └──────────────────────────┘
 │  └──────────────────────────────┘                       │
 │  Private subnet 10.0.11.0/24        Private subnet 10.0.12.0/24
 └─────────────────────────────────────────────────────────┘
```

## Change Tracking

| Version | Change | Plan result |
|---|---|---|
| v1.0 | Network: VPC, IGW, 4 subnets, 2 route tables, 4 associations, security group | `13 to add, 0 to change, 0 to destroy` |
| v1.1 | + EC2, EBS volume + attachment, S3 bucket + versioning + encryption + public access block + object; ~ security group | `8 to add, 1 to change, 0 to destroy` |

Details: [CHANGELOG.md](CHANGELOG.md). Git history shows each version as its own commit.

### Resources added in v1.1
| Resource | File | Purpose |
|---|---|---|
| `aws_instance.web` | compute.tf | Amazon Linux 2023 web server, Apache via user data, IMDSv2, encrypted root disk |
| `aws_ebs_volume.data` | storage.tf | 1 GiB encrypted gp3 data disk |
| `aws_volume_attachment.data` | storage.tf | Attaches the disk to the server as `/dev/sdf` |
| `aws_s3_bucket.app` | storage.tf | Bucket with a unique generated name |
| `aws_s3_bucket_versioning.app` | storage.tf | Keeps every object version |
| `aws_s3_bucket_server_side_encryption_configuration.app` | storage.tf | AES-256 encryption at rest |
| `aws_s3_bucket_public_access_block.app` | storage.tf | No public access |
| `aws_s3_object.welcome` | storage.tf | Sample object |

### Resource changed in place
| Resource | Change |
|---|---|
| `aws_security_group.web` | HTTP/HTTPS rules built from `var.web_ingress_ports` with new descriptions; tag `Role = web-server` |

## Repository Structure
```
├── README.md
├── CHANGELOG.md
├── .gitignore
├── terraform/
│   ├── main.tf               # provider, VPC, subnets, routing, security group
│   ├── compute.tf            # EC2 web server (v1.1)
│   ├── storage.tf            # EBS volume, S3 bucket (v1.1)
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tfvars
│   └── .terraform.lock.hcl
├── logs/                     # v1.0 logs + update-*.log for v1.1
└── docs/
    ├── state-management.md   # state and remote backend best practices
    └── screenshots/
```

## Setup Requirements
| Requirement | Detail |
|---|---|
| Terraform ≥ 1.5, AWS CLI v2 | `terraform -version`, `aws --version` |
| IAM user `terraform-user` | Policies **AmazonEC2FullAccess** and **AmazonS3FullAccess** |
| Credentials | `aws configure` (stored outside the repo) |

## Commands (run in `terraform/`)
```powershell
terraform init
terraform state list                     # review existing resources
terraform show                           # review existing state in detail
terraform fmt
terraform validate
terraform plan -out=tfplan               # must show 0 to destroy
terraform apply tfplan
terraform output
terraform state list                     # 21 resources
terraform destroy                        # remove everything when finished
```

## Verification Steps
| Check | Command / place | Expected |
|---|---|---|
| Plan is safe | `logs/update-02-plan.log` | `8 to add, 1 to change, 0 to destroy` |
| Web server running | `aws ec2 describe-instances` / EC2 console | State `running`, status checks 3/3 |
| Web page | `curl.exe http://<web_public_ip>` / browser | *Hello from the Terraform web server* |
| Data disk attached | EC2 → Volumes | 1 GiB volume `In-use`, attached as `/dev/sdf` |
| Bucket versioning | `aws s3api get-bucket-versioning` | `"Status": "Enabled"` |
| Bucket encryption | `aws s3api get-bucket-encryption` | `"SSEAlgorithm": "AES256"` |
| Public access | `aws s3api get-public-access-block` | all four settings `true` |

## Logs
| File | Content |
|---|---|
| `logs/update-01-state-before.log` | `state list` + `show` before the change |
| `logs/update-02-plan.log` | Recorded plan of the change |
| `logs/update-03-apply.log` | Apply output and new outputs |
| `logs/update-04-state-after.log` | `state list` after the change |
| `logs/update-05-verify.log` | AWS CLI checks of EC2, EBS and S3 |
| `logs/update-06-destroy.log` | Clean-up |

## Screenshots
| # | Evidence | Image |
|---|---|---|
| 1 | EC2 instance running | ![](docs/screenshots/update-01-ec2-running.png) |
| 2 | Web page in the browser | ![](docs/screenshots/update-02-web-page.png) |
| 3 | EBS data volume attached | ![](docs/screenshots/update-03-ebs-volume.png) |
| 4 | S3 bucket versioning enabled | ![](docs/screenshots/update-04-s3-versioning.png) |
| 4b | S3 default encryption (SSE-S3) | ![](docs/screenshots/update-04-s3-encryption.png) |
| 5 | Security group inbound rules | ![](docs/screenshots/update-05-security-group.png) |

## State Management
See **[docs/state-management.md](docs/state-management.md)**: what the state is, how it was reviewed, how to read a plan safely, state commands, and remote backend (S3 + locking) best practices.

## Cost
VPC resources are free. The t3.micro instance (~$0.0112/h), its public IPv4 (~$0.005/h), 9 GiB of gp3 and a tiny S3 bucket cost about **$0.02 per hour** in ap-south-1 – a few rupees if destroyed the same day.

## Author
**Jilbert Ekka** – RHCSA Certified | Linux & DevOps
