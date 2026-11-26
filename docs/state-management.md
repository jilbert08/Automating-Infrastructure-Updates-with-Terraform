# Terraform State Management and Remote Backend Best Practices

## 1. What the state file is
Terraform keeps a record of every resource it created in **`terraform.tfstate`** (JSON).
It maps each block in the code to the real object in AWS, for example:

| In the code | In AWS (from the state) |
|---|---|
| `aws_vpc.main` | `vpc-0a1b2c3d4e5f...` |
| `aws_instance.web` | `i-0123456789abcdef0` |
| `aws_s3_bucket.app` | `terraform-vpc-dev-20261126...` |

On every `plan`, Terraform compares **code ↔ state ↔ real AWS** and shows only the difference.
Without the state, Terraform would not know these resources exist and would try to create them again.

## 2. How state was used in this project
| Moment | Command | What it showed |
|---|---|---|
| Before the change | `terraform state list` | The 13 network resources of v1.0 |
| Before the change | `terraform show` | All attributes of those resources (IDs, CIDRs, rules) |
| Planning the change | `terraform plan -out=tfplan` | `8 to add, 1 to change, 0 to destroy` – nothing existing is replaced |
| After the change | `terraform state list` | 21 resources (13 + 8) |

Logs: `logs/update-01-state-before.log`, `logs/update-02-plan.log`, `logs/update-04-state-after.log`.

## 3. Reading the plan safely
| Symbol | Meaning | Risk |
|---|---|---|
| `+` create | A new resource | Safe |
| `~` update in-place | The resource is changed without being recreated | Usually safe – read what changes |
| `-/+` destroy and then create replacement | The resource is **deleted and recreated** (new ID, data lost, downtime) | **Dangerous** – stop and check |
| `-` destroy | The resource is deleted | **Dangerous** unless intended |

Rule used here: **apply only when the summary line shows `0 to destroy`** and no `-/+` appears.

Protection added in the code: `lifecycle { ignore_changes = [ami] }` on the EC2 instance.
The AMI data source always picks the newest Amazon Linux image; without this setting, a new image release would make the next plan **replace** the running server.

## 4. Useful state commands
| Command | Use |
|---|---|
| `terraform state list` | List all managed resources |
| `terraform state show aws_instance.web` | All attributes of one resource |
| `terraform show` | The whole state in readable form |
| `terraform plan -refresh-only` | Detect **drift**: changes made outside Terraform (for example in the console) |
| `terraform state mv <old> <new>` | Rename a resource in the code without recreating it |
| `terraform state rm <address>` | Stop managing a resource (it stays in AWS) |
| `terraform import <address> <id>` | Bring an existing AWS resource under Terraform |

Never edit `terraform.tfstate` by hand.

## 5. Why the state must never be committed to Git
- It can contain **sensitive values** (passwords, keys, private IPs, user data).
- Two people with two copies of the state overwrite each other's changes.
- It is excluded in `.gitignore` (`*.tfstate`, `*.tfstate.*`).

## 6. Remote backend best practices
A **local** state file (on one laptop) is fine for learning, but in a team or pipeline the state belongs in a **remote backend**.

| Best practice | Why |
|---|---|
| Store state in **S3** | Shared, durable, not on a laptop |
| Enable **versioning** on the state bucket | Restore an older state after a mistake |
| Enable **encryption** (SSE-S3 or SSE-KMS) and **block public access** | State contains sensitive data |
| Enable **state locking** | Two `apply` runs at the same time cannot corrupt the state |
| One state per environment (`dev/`, `prod/` keys or separate buckets) | A change in dev cannot touch prod |
| Least-privilege IAM for the bucket | Only the pipeline and admins can read or write state |
| Never create the state bucket with the same configuration that uses it | Avoids a chicken-and-egg problem; create it once separately |

### Example S3 backend (Terraform 1.10+ with native S3 locking)
```hcl
terraform {
  backend "s3" {
    bucket       = "jilbert-terraform-state"       # created beforehand, versioning + encryption on
    key          = "terraform-vpc/dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true                            # S3 lock file, no DynamoDB table needed
  }
}
```
Older setups use a DynamoDB table for locking: `dynamodb_table = "terraform-locks"` instead of `use_lockfile`.

### Moving from local to remote state
1. Create the state bucket (versioning, encryption, public access blocked).
2. Add the `backend "s3"` block to `main.tf`.
3. Run `terraform init -migrate-state` and answer `yes` – Terraform copies the local state to S3.
4. Check with `terraform state list`, then delete the local `terraform.tfstate` copy.

This project keeps the **local backend** (single learner, short-lived lab); the steps above are documented for team use.
