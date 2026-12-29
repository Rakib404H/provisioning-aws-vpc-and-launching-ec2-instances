Deploying MySQL in a Private Subnet on AWS using Docker Compose
Overview
In this lab, we will deploy a MySQL server on an EC2 instance within a private subnet. The setup will ensure that the MySQL server is securely configured, protecting its data and operations.

alt text

Now, we're tasked with deploying a MySQL server on any EC2 instance within that private subnet. This means we'll need to take careful steps to ensure the MySQL server is securely configured to safeguard its data and operations. Let's dive into deploying the MySQL server in the private subnet.

Step 1: VPC and Subnet Configuration
Create a VPC

CIDR: 10.0.0.0/16
Create a Private Subnet

CIDR: 10.0.1.0/24
Availability Zone: ap-southeast-1a
Do not enable Auto-assign Public IPv4 Address
Create a Public Subnet

CIDR: 10.0.2.0/24
Availability Zone: ap-southeast-1a
Enable Auto-assign Public IPv4 Address
alt text

Create an Internet Gateway (IGW)

Attach the IGW to the VPC.
alt text

Create a NAT Gateway

Go to the VPC Dashboard in the AWS Management Console.
In the left-hand menu, click on "NAT Gateways".
Click "Create NAT Gateway".
Select the public subnet (10.0.2.0/24).
Allocate an Elastic IP for the NAT Gateway.
Click "Create a NAT Gateway".
alt text

Create and Configure Route Tables

Public Route Table:

Add a route with Destination: 0.0.0.0/0 and Target: IGW.
Associate the route table with the public subnet.
alt text

alt text

Private Route Table:

Add a route with Destination: 0.0.0.0/0 and Target: NAT Gateway ID (select the NAT Gateway created above).
Associate the route table with the private subnet.
alt text

alt text

Create a Security Group for MySQL

Inbound Rules:

Type: MySQL/Aurora
Protocol: TCP
Port: 3306
alt text

Outbound Rules:

Allow all outbound traffic
alt text

Network Diagram
alt text

Step 2: Launch and Connect to EC2 Instance
Launch a Bastion Host in the Public Subnet

AMI: Ubuntu Server 24.04 LTS
Instance Type: t2.micro (or as needed)
Network: Select the VPC and public subnet created earlier
Security Group: Create or use a security group that allows SSH access (port 22) from your IP.
Key-pair: Create a key pair named my-key.pem and save it securely.
Launch MySQL EC2 Instance in the Private Subnet

AMI: Ubuntu Server 24.04 LTS
Instance Type: t2.micro (or as needed)
Network: Select the VPC and private subnet created earlier
Security Group: Select the MySQL security group
Key-pair: Select the key pair created earlier
alt text

Connect to the Bastion Host

Open a terminal where you saved the key pair and run:

chmod 400 "my-key.pem"
ssh -i "my-key.pem" ubuntu@<Public_IP_of_Bastion_Host>
alt text

Copy the Key Pair to the Public Instance:

On your local machine, run the following command to copy the key pair to the public instance:

scp -i <My-key.pem> <My-key.pem> ubuntu@<public_instance_ip>:~
Replace <public_instance_ip> with the public IP address of the public instance and the <My-key.pem> with the keypair.

alt text

Connect to the MySQL Instance from the Bastion Host

After coping the keypair into the public instance, ssh into public instance

ssh -i "my-key.pem" ubuntu@<Public_IP_of_Bastion_Host>
change the file permissions of the copied key pair:

chmod 400 "my-key.pem"
ssh into the private instance from the public instance:

ssh -i "my-key.pem" ubuntu@<Private_IP_of_MySQL_Instance>
alt text

Remember to Replace the <private_instance_ip> with the private IP address of the Mysql instance.

Now, We are currently within the private MySQL instance. Here we will deploy MySQL using docker compose.

alt text

Update and Upgrade MySQL Server:
sudo apt update
sudo apt upgrade -y
Step 6: Install Docker and Docker Compose
Install Necessary Packages:

   sudo apt install -y apt-transport-https ca-certificates curl software-properties-common
Download the GPG key and save it in /etc/apt/keyrings directory:

   sudo mkdir -p /etc/apt/keyrings
   curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
Add the Docker repository to your APT sources list:

   echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
Update the APT package index and install Docker:

   sudo apt-get update
   sudo apt-get install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
Install Docker Compose:

   sudo curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
   sudo chmod +x /usr/local/bin/docker-compose
Verify Installation:

   docker-compose --version
Step 7: Configure and Deploy MySQL with Docker Compose
Create Docker Compose File:

   sudo nano docker-compose.yml
Paste the Following Configuration:

version: '3.8'

services:
  db:
    image: mysql:latest
    container_name: mysql-db
    restart: always
    environment:
      MYSQL_ROOT_PASSWORD: poridhi_pass
      MYSQL_DATABASE: poridhi
      MYSQL_USER: poridhi_user
      MYSQL_PASSWORD: poridhi_24
    volumes:
      - mysql_data:/var/lib/mysql
    ports:
      - "3306:3306"

volumes:
  mysql_data:
Deploy MySQL Container:

   sudo docker-compose up -d
Step 8: Verify MySQL Installation
Check Running Containers:

   sudo docker ps
You should see an output listing the mysql-db container along with its status. The status should indicate that the container is up and running.

alt text

Access the MySQL Container:

   sudo docker exec -it mysql-db mysql -u poridhi_user -p
When prompted, enter the password (poridhi_24).

alt text

Check MySQL Version:

   SELECT VERSION();
This should display the MySQL version indicating that MySQL is running correctly.

alt text

Verify Database and User:

Show Databases:

SHOW DATABASES;
You should see the poridhi database listed among the default MySQL databases.

Use the poridhi Database:

USE poridhi;
Create a Test Table:

CREATE TABLE test_table (id INT PRIMARY KEY, name VARCHAR(50));
Insert Data into the Test Table:

INSERT INTO test_table (id, name) VALUES (1, 'Test Name');
Query the Test Table:

SELECT * FROM test_table;
You should see the data you inserted, confirming that the database is functioning correctly.

Exit the MySQL Prompt:

   EXIT;
alt text

Conclusion
Congratulations! You have successfully deployed a MySQL server in a private subnet on AWS using Docker and Docker Compose. This setup ensures secure access and configuration, protecting the MySQL server's data and operations. By following the verification steps, you can confirm that MySQL is installed, running, and accessible on your EC2 instance within the private subnet.
