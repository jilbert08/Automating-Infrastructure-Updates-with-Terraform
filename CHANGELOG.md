# Changelog

## v1.1 – Compute and storage (Week 5 · Task 2)
**Plan result:** `8 to add, 1 to change, 0 to destroy`

### Added
- `terraform/compute.tf`
  - `data.aws_ami.al2023` – latest Amazon Linux 2023 image
  - `aws_instance.web` – t3.micro web server in public subnet 1, Apache installed by user data, IMDSv2 required, encrypted gp3 root disk, `ignore_changes = [ami]`
- `terraform/storage.tf`
  - `aws_ebs_volume.data` + `aws_volume_attachment.data` – 1 GiB encrypted gp3 data disk on `/dev/sdf`
  - `aws_s3_bucket.app` – bucket with unique name from `bucket_prefix`
  - `aws_s3_bucket_versioning.app` – versioning enabled
  - `aws_s3_bucket_server_side_encryption_configuration.app` – SSE-S3 (AES-256)
  - `aws_s3_bucket_public_access_block.app` – all public access blocked
  - `aws_s3_object.welcome` – sample object
- Variables: `instance_type`, `web_ingress_ports`, `data_volume_size`
- Outputs: `web_instance_id`, `web_ami_id`, `web_public_ip`, `web_url`, `data_volume_id`, `s3_bucket_name`, `s3_bucket_arn`
- `docs/state-management.md` – state management and remote backend best practices

### Changed (in place, no replacement)
- `aws_security_group.web` – HTTP/HTTPS rules generated from `var.web_ingress_ports` (dynamic block), new rule descriptions, tag `Role = web-server`

### Removed
- Nothing

## v1.0 – Basic network (Week 5 · Task 1)
**Plan result:** `13 to add, 0 to change, 0 to destroy`
- VPC `10.0.0.0/16`, Internet Gateway, 2 public + 2 private subnets in 2 AZs, public and private route tables with 4 associations, web security group (80, 443, 22)
