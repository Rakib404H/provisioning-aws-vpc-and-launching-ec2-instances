# Deploying MySQL in a Private Subnet on AWS

A hands-on lab for building a secure AWS network and running MySQL on an EC2 instance using Docker Compose. The database instance is placed in a private subnet, while SSH access is provided through a bastion host in a public subnet.

This guide is based on the practice lab captured in [sample.md](sample.md).

## Architecture

```mermaid
flowchart LR
    User[Your computer]
    IGW[Internet gateway]
    NAT[NAT gateway]
    Bastion[Bastion host<br/>Public subnet<br/>10.0.2.0/24]
    MySQL[MySQL EC2 + Docker<br/>Private subnet<br/>10.0.1.0/24]

    User -->|SSH 22| IGW
    IGW --> Bastion
    Bastion -->|SSH 22| MySQL
    MySQL -->|Outbound| NAT
    NAT --> IGW
```

The lab uses:

- VPC: `10.0.0.0/16`
- Public subnet: `10.0.2.0/24`, availability zone `ap-southeast-1a`
- Private subnet: `10.0.1.0/24`, availability zone `ap-southeast-1a`
- Internet gateway for public subnet internet access
- NAT gateway for private subnet package updates and outbound access
- Bastion EC2 instance running Ubuntu 24.04
- Private MySQL EC2 instance running Ubuntu 24.04
- Docker and Docker Compose running MySQL 8.4
- An encrypted Docker volume for persistent database data

> The private instance receives no public IPv4 address. It can be reached only through the bastion.

## Prerequisites

- An AWS account with permission to create VPC, EC2, networking, and security group resources
- AWS Management Console access
- A key pair saved locally as `my-key.pem`
- A public IP address or approved CIDR for bastion SSH access
- A client terminal with SSH and SCP

## 1. Create the VPC

1. Open **VPC > Your VPCs**.
2. Create a VPC with:
   - Name: `mysql-lab-vpc`
   - IPv4 CIDR: `10.0.0.0/16`
   - DNS hostnames: enabled
   - DNS resolution: enabled

## 2. Create subnets

Create these subnets in the VPC and availability zone `ap-southeast-1a`:

| Subnet | CIDR | Public IPv4 |
| --- | --- | --- |
| Public | `10.0.2.0/24` | Enabled |
| Private | `10.0.1.0/24` | Disabled |

The public subnet is used by the bastion. The private subnet is used by the MySQL instance.

## 3. Create and attach an internet gateway

1. Create an internet gateway named `mysql-lab-igw`.
2. Attach it to `mysql-lab-vpc`.

## 4. Create the NAT gateway

1. Open **VPC > NAT gateways**.
2. Create a NAT gateway in the public subnet.
3. Allocate or select an Elastic IP.
4. Wait until the NAT gateway state is `Available`.

The private instance uses the NAT gateway for outbound internet access, including package and container image downloads.

## 5. Configure route tables

### Public route table

Create `mysql-lab-public-rt` and:

- Add route `0.0.0.0/0 -> Internet Gateway`
- Associate it with `10.0.2.0/24`

### Private route table

Create `mysql-lab-private-rt` and:

- Add route `0.0.0.0/0 -> NAT Gateway`
- Associate it with `10.0.1.0/24`

## 6. Create security groups

### Bastion security group

Name: `mysql-lab-bastion-sg`

| Direction | Protocol | Port | Source |
| --- | --- | --- | --- |
| Inbound | TCP | 22 | Your public IP `/32` or approved CIDR |
| Outbound | All | All | `0.0.0.0/0` |

### MySQL security group

Name: `mysql-lab-mysql-sg`

| Direction | Protocol | Port | Source |
| --- | --- | --- | --- |
| Inbound | TCP | 22 | Bastion security group |
| Inbound | TCP | 3306 | Approved application/private CIDR |
| Outbound | All | All | `0.0.0.0/0` |

Do not expose SSH or MySQL directly to `0.0.0.0/0`.

## 7. Launch the EC2 instances

### Bastion

- AMI: Ubuntu Server 24.04 LTS
- Instance type: `t3.micro` or the smallest allowed instance type
- Subnet: public subnet
- Public IPv4: enabled
- Security group: `mysql-lab-bastion-sg`
- Key pair: `my-key`

### MySQL host

- AMI: Ubuntu Server 24.04 LTS
- Instance type: `t3.micro` or the smallest allowed instance type
- Subnet: private subnet
- Public IPv4: disabled
- Security group: `mysql-lab-mysql-sg`
- Key pair: `my-key`

Record the bastion public IP and MySQL private IP from the EC2 console.

## 8. Connect through the bastion

Protect the local key:

```bash
chmod 400 my-key.pem
```

Copy the key to the bastion:

```bash
scp -i my-key.pem my-key.pem ubuntu@<BASTION_PUBLIC_IP>:~
```

Connect to the bastion:

```bash
ssh -i my-key.pem ubuntu@<BASTION_PUBLIC_IP>
```

On the bastion, protect the copied key and connect to the private instance:

```bash
chmod 400 my-key.pem
ssh -i my-key.pem ubuntu@<MYSQL_PRIVATE_IP>
```

The private instance should not have a public IP and is reachable only through this bastion path.

## 9. Install Docker on the MySQL host

Run these commands on the private MySQL instance:

```bash
sudo apt update
sudo apt upgrade -y
sudo apt install -y ca-certificates curl

sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" |
  sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin

sudo systemctl enable --now docker
sudo docker compose version
```

## 10. Deploy MySQL with Docker Compose

Create the Compose file:

```bash
sudo mkdir -p /opt/mysql
sudo nano /opt/mysql/docker-compose.yml
```

Use this configuration:

```yaml
services:
  db:
    image: mysql:8.4
    container_name: mysql-db
    restart: unless-stopped
    environment:
      MYSQL_ROOT_PASSWORD: "replace-with-a-strong-root-password"
      MYSQL_DATABASE: "poridhi"
      MYSQL_USER: "poridhi_user"
      MYSQL_PASSWORD: "replace-with-a-strong-user-password"
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql

volumes:
  mysql_data:
```

Replace both password placeholders before starting the container.

Start MySQL:

```bash
sudo docker compose -f /opt/mysql/docker-compose.yml up -d
sudo docker ps
```

The `mysql_data` named volume preserves database files across container restarts.

## 11. Verify MySQL

Open a MySQL shell:

```bash
sudo docker exec -it mysql-db \
  mysql -u poridhi_user -p
```

Enter `poridhi_user`'s password, then run:

```sql
SELECT VERSION();
SHOW DATABASES;
USE poridhi;

CREATE TABLE test_table (
  id INT PRIMARY KEY,
  name VARCHAR(50)
);

INSERT INTO test_table VALUES (1, 'Test Name');
SELECT * FROM test_table;
EXIT;
```

To inspect the container logs:

```bash
sudo docker logs mysql-db
```

## 12. Operational checks

- Confirm the private instance has no public IPv4 address.
- Confirm the private route table sends `0.0.0.0/0` to the NAT gateway.
- Confirm the public route table sends `0.0.0.0/0` to the internet gateway.
- Confirm the bastion security group permits only approved SSH source addresses.
- Confirm MySQL port `3306` is not open to the internet.
- Back up the Docker volume before deleting or replacing the host.

## 13. Cleanup

Delete resources in an order that avoids dependency errors:

1. Terminate the EC2 instances.
2. Delete the NAT gateway and wait for deletion.
3. Release the NAT Elastic IP.
4. Delete subnet route table associations and the route tables.
5. Delete subnets.
6. Detach and delete the internet gateway.
7. Delete security groups.
8. Delete the VPC.

Stop or remove MySQL data only after confirming backups are no longer needed.

## Source

The original practice notes and screenshots are retained in [sample.md](sample.md). This README organizes those notes into a complete lab workflow.
