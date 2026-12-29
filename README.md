# Deploying MySQL in a Private Subnet on AWS

A hands-on lab for building a secure AWS network and running MySQL on an EC2 instance using Docker Compose. The database instance is placed in a private subnet, while SSH access is provided through a public server.

## Architecture

![AWS private MySQL network diagram](docs/screenshots/network-diagram.svg)

*The public IP shown in the lab screenshot is from a temporary practice account and is not sensitive.*

The lab uses:

- VPC: `Rakibs-vpc-1`
- Public subnet: `public-subnet`, CIDR `10.0.1.0/24`, availability zone `ap-southeast-1a`
- Private subnet: `private-subnet`, CIDR `10.0.2.0/24`, availability zone `ap-southeast-1a`
- Internet gateway: `my-IGW`
- NAT gateway: `my-NGW`
- Public server EC2 instance running Ubuntu 24.04
- Private MySQL EC2 instance running Ubuntu 24.04
- Docker and Docker Compose running MySQL
- An encrypted Docker volume for persistent database data

> The private instance receives no public IPv4 address. It can be reached only through the public server.

## Prerequisites

- An AWS account with permission to create VPC, EC2, networking, and security group resources
- AWS Management Console access
- Key pairs saved locally as `public-server.pem` and `MySQL-server.pem`
- A public IP address or approved CIDR for public server SSH access
- A client terminal with SSH and SCP

## 1. Create the VPC

1. Open **VPC > Your VPCs**.
2. Create a VPC with:
   - Name: `Rakibs-vpc-1`
   - IPv4 CIDR: `10.0.0.0/16`

![Rakibs-vpc-1 resource map](docs/screenshots/vpc-resource-map.png)

The resource map shows `public-subnet`, `private-subnet`, `public-rt`, `private-rt`, `my-IGW`, and `my-NGW` connected inside `Rakibs-vpc-1`.

## 2. Create subnets

Create these subnets in the VPC and availability zone `ap-southeast-1a`:

| Subnet | CIDR | Public IPv4 |
| --- | --- | --- |
| Public: `public-subnet` | `10.0.1.0/24` | Enabled |
| Private: `private-subnet` | `10.0.2.0/24` | Disabled |

The public subnet is used by the public server. The private subnet is used by the MySQL instance.

## 3. Create and attach an internet gateway

1. Create an internet gateway named `my-IGW`.
2. Attach it to `Rakibs-vpc-1`.

## 4. Create the NAT gateway

1. Open **VPC > NAT gateways**.
2. Create a NAT gateway in the public subnet (`10.0.1.0/24`).
3. Allocate or select an Elastic IP.
4. Wait until the NAT gateway state is `Available`.

The private instance uses the NAT gateway for outbound internet access, including package and container image downloads.

## 5. Configure route tables

### Public route table

Create `public-rt` and:

- Add route `0.0.0.0/0 -> Internet Gateway`
- Associate it with `10.0.1.0/24`

### Private route table

Create `private-rt` and:

- Add route `0.0.0.0/0 -> NAT Gateway`
- Associate it with `10.0.2.0/24`

## 6. Create security groups

### Public server security group

Name: `allow ssh`

| Direction | Protocol | Port | Source |
| --- | --- | --- | --- |
| Inbound | TCP | 22 | Your public IP `/32` or approved CIDR |
| Outbound | All | All | `0.0.0.0/0` |

### MySQL security group

Use `allow ssh` for the MySQL server and add the MySQL rule below:

| Direction | Protocol | Port | Source |
| --- | --- | --- | --- |
| Inbound | TCP | 22 | Public server security group |
| Inbound | TCP | 3306 | Approved application/private CIDR |
| Outbound | All | All | `0.0.0.0/0` |

Do not expose SSH or MySQL directly to `0.0.0.0/0`.

## 7. Launch the EC2 instances

### Public server

- AMI: Ubuntu Server 24.04 LTS
- Instance type: `t2.micro`
- Subnet: `public-subnet`
- Public IPv4: enabled
- Security group: `allow ssh`
- Key pair: `public-server.pem`

### MySQL server

- AMI: Ubuntu Server 24.04 LTS
- Instance type: `t2.micro`
- Subnet: `private-subnet`
- Public IPv4: disabled
- Security group: `allow ssh`
- Key pair: `MySQL-server.pem`

![MySQL-server instance launch](docs/screenshots/launch-mysql-server.png)

![MySQL-server launch settings](docs/screenshots/mysql-launch-settings.png)

Use the public server IP `47.129.242.87` and MySQL server private IP `10.0.2.186` for this practice environment.

![Running EC2 instances](docs/screenshots/ec2-instances-running.png)

The public IP shown in these screenshots belongs to a temporary practice account and is not sensitive.

The public IP and private IP above are sample values from this lab run. Update them when recreating the lab.

## 8. Connect through the public server

Protect the local key:

```bash
chmod 400 public-server.pem
```

Copy `MySQL-server.pem` to the public server:

```bash
scp -i public-server.pem MySQL-server.pem ubuntu@47.129.242.87:~
```

Connect to the public server:

```bash
ssh -i public-server.pem ubuntu@47.129.242.87
```

![Public server SSH connection](docs/screenshots/public-server-terminal.png)

On the public server, protect the copied MySQL key and connect to the private MySQL server:

```bash
chmod 400 MySQL-server.pem
ssh -i MySQL-server.pem ubuntu@10.0.2.186
```

The MySQL server should not have a public IP and is reachable only through the public server.

## 9. Install Docker on the MySQL server

Run these commands on the private MySQL server:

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

![Private MySQL host update](docs/screenshots/mysql-host-update.png)

## 10. Deploy MySQL with Docker Compose

Copy the repository's root `docker-compose.yml` to the public server:

```bash
scp -i public-server.pem docker-compose.yml ubuntu@47.129.242.87:~
```

On the public server, copy the Compose file to the MySQL server:

```bash
scp -i MySQL-server.pem docker-compose.yml ubuntu@10.0.2.186:~
```

SSH to the MySQL server from the public server:

```bash
ssh -i MySQL-server.pem ubuntu@10.0.2.186
```

On the MySQL server, move the file to `/opt/mysql` and start MySQL:

```bash
sudo mkdir -p /opt/mysql
sudo mv docker-compose.yml /opt/mysql/docker-compose.yml
sudo docker compose -f /opt/mysql/docker-compose.yml up -d
sudo docker ps
```

Replace the example passwords in [docker-compose.yml](docker-compose.yml) before deployment.

The `mysql_data` named volume preserves database files across container restarts.

## 11. Verify MySQL

Open a MySQL shell:

```bash
sudo docker exec -it mysql-db \
  mysql -u poridhi_user -p
```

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

## 12. Result

The deployed setup demonstrates a public EC2 entry point, a private MySQL EC2 instance, Docker-based MySQL deployment, persistent storage, and secure SSH access through the public server.
