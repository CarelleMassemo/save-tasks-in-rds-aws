variable "region" {
  type = string
  default = "us-east-1"
  description = "Région AWS pour le déploiement"
}

variable "ami" {
  type = string
  default = "ami-0b6d9d3d33ba97d99"
  description = "L'AMI utiliser par le system d'exploitation "
}

variable "instance_type" {
  type = string
  default = "t3.micro"
  description = "le type d'instance utiliser par l'AMI "
}

 variable "key_name" {
  type = string
  default = "kubernetes_key"
  description = "le nom de la clé à utiliser pour se connecter au system"
}


variable "cidr_vpc" {
  type = string
  default = "10.0.0.0/16"
  description = "Plage d'adresses CIDR du VPC"
}

variable "azs" {
  type = list(string)
  default = ["us-east-1a", "us-east-1b"]
  description = "Zones de disponibilité"
}

variable "subnet_private" {
  type = list(string)
  default = ["10.0.3.0/24", "10.0.4.0/24"]
  description = "CIDR des sous-réseaux privés"
}

variable "subnet_public" {
  type = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
  description = "CIDR des sous-réseaux public"
}

variable "engine" {
  type = string
  default = "postgres"
  description = "Type de moteur de base de données"
}

variable "engine_version" {
  type = string
  default = "16"
  description = "Version du moteur de base de données"
}

variable "allocated_storage" {
  type = number
  default = 20
  description = "Stockage alloué pour l'instance RDS"
}

variable "max_allocated_storage" {
  type = number
  default = 50
  description = "Stockage maximal alloué pour l'instance RDS"
}

variable "instance_class" {
  type = string
  default = "db.t4g.micro"
  description = "Type d'instance pour l'instance RDS"
}

variable "db_name" {
  type = string
  default = "taskdb"
  description = "Nom de la base de données"
}

variable "db_username" {
  type = string
  default = "taskuser"
  description = "Nom d'utilisateur pour la base de données"
}

variable "db_password" {
  type = string
  #default = var.db_password
  description = "Mot de passe pour la base de données"
  sensitive = true
}

