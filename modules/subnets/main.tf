resource "aws_subnet" "rag_subnet_v4" {
    vpc_id = var.vpc_id
    cidr_block = var.rag_cidr_subnet
    availability_zone = var.availability_zone
    tags = {
        Name = "rag_subnet_v4"
        
    }
  
}
resource "aws_internet_gateway" "rag_igw" {
    vpc_id = var.vpc_id
    tags = {
        Name = "${var.env_prefix}-igw"
    }
  
}

resource "aws_route_table" "rag_route_table" {
    vpc_id = var.vpc_id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.rag_igw.id
    }
    tags = {
        Name = "${var.env_prefix}-route-table"
    }
  
}
resource "aws_route_table_association" "rag_route_table_association" {
    subnet_id      = aws_subnet.rag_subnet_v4.id
    route_table_id = aws_route_table.rag_route_table.id
  
}
