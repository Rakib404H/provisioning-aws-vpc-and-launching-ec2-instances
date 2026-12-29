# AWS private MySQL lab

Terraform project for the lab described in [sample.md](sample.md): an Ubuntu 24.04 MySQL EC2 instance in a private subnet, reached through an SSH bastion in a public subnet.

## Architecture

- VPC: `10.0.0.0/16`
- Public subnet: `10.0.2.0/24`
- Private subnet: `10.0.1.0/24`
- Internet gateway and public route table
- NAT gateway and private route table
- Bastion security group: SSH from a caller-controlled CIDR
- MySQL security group: SSH from bastion and MySQL traffic from the private/application CIDR
- Ubuntu 24.04 bastion and MySQL instances
- MySQL 8 container using Docker Compose and a persistent volume

## Prerequisites

- Terraform 1.6 or later
- An AWS account and configured AWS credentials
- An existing EC2 key pair in the target region
- A public IP/authorized CIDR for SSH access

## Deploy

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set aws_region, key_pair_name,
# allowed_ssh_cidr, mysql_root_password, and mysql_password.
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

The MySQL password variables are marked sensitive. Never commit `terraform.tfvars`.

## Connect

The bastion public IP and private MySQL IP are printed by Terraform:

```bash
chmod 400 my-key.pem
scp -i my-key.pem my-key.pem ubuntu@<bastion-public-ip>:~
ssh -i my-key.pem ubuntu@<bastion-public-ip>

# On the bastion:
chmod 400 my-key.pem
ssh -i my-key.pem ubuntu@<mysql-private-ip>
```

On the private instance, verify the container:

```bash
sudo docker ps
sudo docker compose -f /opt/mysql/docker-compose.yml exec db \
  mysql -u poridhi_user -p
```

The private instance has no public IP and cannot be reached directly from the internet.

## Destroy

```bash
terraform destroy
```
