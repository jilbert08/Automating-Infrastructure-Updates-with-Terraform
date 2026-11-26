# ------------------------------------------------------------
# Storage (added in v1.1)
#   1) Extra EBS data disk attached to the web server
#   2) S3 bucket with versioning, server-side encryption and no public access
# ------------------------------------------------------------

# 1) EBS data volume - must be in the same Availability Zone as the instance
resource "aws_ebs_volume" "data" {
  availability_zone = aws_instance.web.availability_zone
  size              = var.data_volume_size
  type              = "gp3"
  encrypted         = true

  tags = {
    Name = "${var.project_name}-${var.environment}-web-data"
  }
}

resource "aws_volume_attachment" "data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.data.id
  instance_id = aws_instance.web.id
}

# 2) S3 bucket - AWS adds a unique suffix to the prefix (bucket names are global)
resource "aws_s3_bucket" "app" {
  bucket_prefix = "${var.project_name}-${var.environment}-"
  force_destroy = true # lets "terraform destroy" delete the bucket even with object versions inside

  tags = {
    Name = "${var.project_name}-${var.environment}-app-bucket"
  }
}

# Keep every version of every object (protects against overwrite and delete)
resource "aws_s3_bucket_versioning" "app" {
  bucket = aws_s3_bucket.app.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt every object at rest with S3-managed keys (SSE-S3, AES-256)
resource "aws_s3_bucket_server_side_encryption_configuration" "app" {
  bucket = aws_s3_bucket.app.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Block all public access to the bucket
resource "aws_s3_bucket_public_access_block" "app" {
  bucket = aws_s3_bucket.app.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Sample file so the bucket is not empty (shows encryption and versioning in the console)
resource "aws_s3_object" "welcome" {
  bucket       = aws_s3_bucket.app.id
  key          = "welcome.txt"
  content      = "Created by Terraform for ${var.project_name} (${var.environment})."
  content_type = "text/plain"

  depends_on = [
    aws_s3_bucket_versioning.app,
    aws_s3_bucket_server_side_encryption_configuration.app,
  ]
}
