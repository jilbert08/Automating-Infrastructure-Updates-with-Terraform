# ------------------------------------------------------------
# Compute: EC2 web server in the first public subnet (added in v1.1)
# ------------------------------------------------------------

# Latest Amazon Linux 2023 image (x86_64) published by Amazon
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# Script that runs once when the server boots: installs Apache and creates a web page
locals {
  web_user_data = <<-EOT
    #!/bin/bash
    dnf install -y httpd
    TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
    INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
    AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)
    echo "<h1>Hello from the Terraform web server</h1>" > /var/www/html/index.html
    echo "<p>Project: ${var.project_name} (${var.environment})</p>" >> /var/www/html/index.html
    echo "<p>Instance: $INSTANCE_ID</p>" >> /var/www/html/index.html
    echo "<p>Availability Zone: $AZ</p>" >> /var/www/html/index.html
    systemctl enable --now httpd
  EOT
}

resource "aws_instance" "web" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.web.id]
  associate_public_ip_address = true

  # replace() removes Windows line endings so the Linux script always runs
  user_data = replace(local.web_user_data, "\r", "")

  # Require IMDSv2 (more secure instance metadata)
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Encrypted 8 GiB gp3 root disk
  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-web"
    Role = "web-server"
  }

  # A newer Amazon Linux image must NOT replace (destroy) the running server
  lifecycle {
    ignore_changes = [ami]
  }
}
