variable "availability_zone" {
    description = "The availability zone for the subnets"
    type        = string
    default     = "eu-central-1a"
}

variable "rag_cidr_vpc_v4" {
    description = "CIDR block for the VPC"
    type        = string
    
  
}
variable "github_deploy_key" {
    description = "GitHub deploy key"
    type        = string
    sensitive = true
  
}
variable "github_secret_webhook" {
    description = "GitHub secret webhook"
    type        = string
    sensitive = true
  
}
variable "ssh_user1_pubkey" {
    description = "SSH public key for user1"
    type        = string
    sensitive = true
  
}
variable "ssh_user2_pubkey" {
    description = "SSH public key for user2"
    type        = string
    sensitive = true
  
}
variable "key_path" {
    description = "Path to the public key file"
    type        = string
  
}
variable "rag_cidr_subnet" {
    description = "CIDR block for the VPC"
    type        = string

  
}


variable "env_prefix" {}
