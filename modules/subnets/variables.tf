variable vpc_id{
    description = "VPC ID"
    type        = string
}
variable availability_zone {
    description = "The availability zone for the subnets"
    type        = string
}
variable "env_prefix" {
    description = "Environment prefix"
    type        = string
  
}
    
variable "rag_cidr_subnet" {
    description = "CIDR block for the VPC"
    type        = string  
}