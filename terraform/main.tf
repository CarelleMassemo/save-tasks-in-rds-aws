terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.36.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.7.0"
    }
  }
}
provider "aws" {
    region = var.region
}

# Création du VPC

resource "aws_vpc" "vpc_task" {
  cidr_block = var.cidr_vpc

  enable_dns_hostnames = true
  enable_dns_support = true

  tags = {
    Name = "vpc_task"
  }
}

# Gateway Internet pour le VPC

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.vpc_task.id

  tags = {
    Name = "igw_task"
  }
}

# subnet public

resource "aws_subnet" "public" {
  count = length(var.subnet_public)
  vpc_id = aws_vpc.vpc_task.id
  cidr_block = var.subnet_public[count.index]
  availability_zone = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-${count.index + 1}"
  }

}

# Table de routage pour le sous-réseau public

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.vpc_task.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = "public-route-table"
  }
}

# Association de la table de routage publique avec le sous-réseau public

resource "aws_route_table_association" "public" {
  count = length(var.subnet_public)
  route_table_id = aws_route_table.public.id
  subnet_id = aws_subnet.public[count.index].id
}

# subnet privé

resource "aws_subnet" "private" {
  count = length(var.subnet_private)
  vpc_id = aws_vpc.vpc_task.id
  cidr_block = var.subnet_private[count.index]
  availability_zone = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "private-subnet-${count.index + 1}"
  }
}

# Table de routage pour le sous-réseau privé

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.vpc_task.id

  tags = {
    Name = "private-route-table"
  }
}

# Association de la table de routage privée avec le sous-réseau privé

resource "aws_route_table_association" "private-1" {
  count = length(var.subnet_private)
  route_table_id = aws_route_table.private.id
  subnet_id = aws_subnet.private[count.index].id
}

# Instance EC2

# creation du security group pour l'instance EC2

resource "aws_security_group" "task_server_sg" {
  name = "task_server_sg"
  description = "Security group for task server EC2 instance"
  vpc_id = aws_vpc.vpc_task.id

  ingress {
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "SSH access from anywhere"
  }

  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP access from anywhere"
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name = "task_server_sg"
  }
}

resource "aws_instance" "server_task" {
  ami = var.ami
  instance_type = var.instance_type
  subnet_id = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.task_server_sg.id]
  associate_public_ip_address = true
  key_name = var.key_name

  tags = {
    Name = "server-task"
  }
}

# groupe de sous-réseaux pour la base de données

resource "aws_db_subnet_group" "db_subnet_group" {
  name = "db-subnet-group"
  description = "Groupe de sous-réseaux pour la base de données"
  subnet_ids = aws_subnet.private[*].id

  tags = {
    Name = "db-subnet-group"
  }
}

# creation du security group pour la base de données

resource "aws_security_group" "rds_sg" {
  name = "rds_private_sg"
  description = "Security group for RDS instance"
  vpc_id = aws_vpc.vpc_task.id

  # règles d'entrer : Autorise le port Postgresql (5432)
  ingress {
    from_port = 5432
    to_port = 5432
    protocol = "tcp"
    description = "Postgresql access from Ec2 instance"

   # clé de sécurité pour autoriser l'accès à la base de données depuis l'instance EC2
    security_groups = [aws_security_group.task_server_sg.id]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "rds_sg"
  }
}

# creation de l'instance RDS

resource "aws_db_instance" "postgres" {
  instance_class = var.instance_class
  allocated_storage = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  #storage_type = var.storage_type
  engine = var.engine
  engine_version = var.engine_version
  db_name = var.db_name
  username = var.db_username
  password = var.db_password

  # configuration réseau et sécurité
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  db_subnet_group_name = aws_db_subnet_group.db_subnet_group.name

  # Désactivation de l'accès public à l'instance RDS
  publicly_accessible = false
  skip_final_snapshot = true

  tags = {
    Name = "private_rds_postgres"
  }
}


# Automatisation de la géneration de l'inventaire ansible avec terraform

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/inventory.ini"
  content = <<-EOF
    [web_servers]
    appserver ansible_host=${aws_instance.server_task.public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=../kubernetes_key.pem

    [all:vars]
    db_host=${aws_db_instance.postgres.address}
    db_name=${aws_db_instance.postgres.db_name}
    db_user=${var.db_username}
    db_port=${aws_db_instance.postgres.port}
    EOF
}


