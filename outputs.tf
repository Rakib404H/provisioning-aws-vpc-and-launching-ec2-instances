output "bastion_public_ip" {
  description = "Public IP of the bastion host"
  value       = aws_instance.bastion.public_ip
}

output "mysql_private_ip" {
  description = "Private IP of the MySQL host"
  value       = aws_instance.mysql.private_ip
}

output "mysql_private_dns" {
  description = "Private DNS name of the MySQL host"
  value       = aws_instance.mysql.private_dns
}
