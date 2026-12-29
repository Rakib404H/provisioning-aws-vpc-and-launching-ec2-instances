variable "aws_region" {
  description = "AWS region where the lab is created"
  type        = string
  default     = "ap-southeast-1"
}

variable "allowed_ssh_cidr" {
  description = "Public CIDR allowed to connect to the bastion"
  type        = string
}

variable "key_pair_name" {
  description = "Name of an existing EC2 key pair"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "mysql_database" {
  description = "Initial MySQL database"
  type        = string
  default     = "poridhi"
}

variable "mysql_user" {
  description = "Initial non-root MySQL user"
  type        = string
  default     = "poridhi_user"
}

variable "mysql_root_password" {
  description = "MySQL root password"
  type        = string
  sensitive   = true
}

variable "mysql_password" {
  description = "Password for the initial non-root MySQL user"
  type        = string
  sensitive   = true
}
