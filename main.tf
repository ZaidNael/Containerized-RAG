provider "aws" {
    region = "eu-central-1"
    
    
}



resource "aws_vpc" "rag_vpc" {
    cidr_block = var.rag_cidr_vpc_v4
    enable_dns_support = true
    enable_dns_hostnames = true
    tags = {
        Name = "${var.env_prefix}-vpc" 
    }
  
}

module "my-rag-subnet" {
  source = "./modules/subnets"
  vpc_id = aws_vpc.rag_vpc.id
  rag_cidr_subnet = var.rag_cidr_subnet
  availability_zone = var.availability_zone
  env_prefix = var.env_prefix
  
}
module "my-rag-webserver" {
  source = "./modules/webservers"
  vpc_id = aws_vpc.rag_vpc.id
  subnet_id = module.my-rag-subnet.subnet.id
  availability_zone = var.availability_zone
  env_prefix = var.env_prefix
  key_path = var.key_path
  github_deploy_key = var.github_deploy_key
  github_secret_webhook = var.github_secret_webhook
  ssh_user1_pubkey = var.ssh_user1_pubkey
  ssh_user2_pubkey = var.ssh_user2_pubkey
  
}



