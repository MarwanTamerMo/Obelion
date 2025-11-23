output "frontend_public_ip" {
  description = "Public IP of frontend server"
  value       = aws_instance.frontend.public_ip
}

output "backend_public_ip" {
  description = "Public IP of backend server"
  value       = aws_instance.backend.public_ip
}

output "rds_endpoint" {
  description = "RDS endpoint"
  value       = aws_db_instance.mysql.endpoint
}

output "rds_address" {
  description = "RDS address"
  value       = aws_db_instance.mysql.address
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}