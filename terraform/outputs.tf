output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "availability_zones" {
  description = "Availability Zones used by the subnets"
  value       = aws_subnet.public[*].availability_zone
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the private route table"
  value       = aws_route_table.private.id
}

output "web_security_group_id" {
  description = "ID of the web security group"
  value       = aws_security_group.web.id
}

# ------------------------------------------------------------
# Added in v1.1: compute and storage
# ------------------------------------------------------------
output "web_instance_id" {
  description = "ID of the EC2 web server"
  value       = aws_instance.web.id
}

output "web_ami_id" {
  description = "Amazon Linux 2023 image used by the web server"
  value       = aws_instance.web.ami
}

output "web_public_ip" {
  description = "Public IP address of the web server"
  value       = aws_instance.web.public_ip
}

output "web_url" {
  description = "Open this in the browser to see the web page"
  value       = "http://${aws_instance.web.public_ip}"
}

output "data_volume_id" {
  description = "ID of the extra EBS data volume"
  value       = aws_ebs_volume.data.id
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.app.bucket
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.app.arn
}
