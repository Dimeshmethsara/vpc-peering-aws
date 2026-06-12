resource "aws_vpc" "primary_vpc" {
    cidr_block = var.primary_vpc_cidr
    provider = aws.primary
    enable_dns_hostnames = true
    enable_dns_support =true
    instance_tenancy = "default"

    tags = {
        Name = "Primary-VPC-${var.primary}"
    }
}

resource "aws_vpc" "secondary_vpc" {
    cidr_block = var.secondary_vpc_cidr
    provider = aws.secondary
    enable_dns_hostnames = true
    enable_dns_support =true
    instance_tenancy = "default"

    tags = {
        Name = "Secondary-VPC-${var.secondary}"
    }
}


resource "aws_subnet" "primary_subnet"{
    provider = aws.primary
    vpc_id = aws_vpc.primary_vpc.id
    cidr_block = var.primary_vpc_cidr
    availability_zone = data.aws_availability_zones.primary.names[0]
    map_public_ip_on_launch = true


    tags = {
        Name = "Primary-Subnet-${var.primary}"
        Environment = "Demo"
    }   
}

resource "aws_subnet" "secondary_subnet"{
    provider = aws.secondary
    vpc_id = aws_vpc.secondary_vpc.id
    cidr_block = var.secondary_vpc_cidr
    availability_zone = data.aws_availability_zones.secondary.names[0]
    map_public_ip_on_launch = true


    tags = {
        Name = "Secondary-Subnet-${var.secondary}"
        Environment = "Demo"
    }   
}

resource "aws_internet_gateway" "primary_igw"{
    provider = aws.primary
    vpc_id = aws_vpc.primary_vpc.id
    tags = {
        Name = "Primary-IGW-${var.primary}"
        Environment = "Demo"
    }
}

resource "aws_internet_gateway" "secondary_igw"{
    provider = aws.secondary
    vpc_id = aws_vpc.secondary_vpc.id
    tags = {
        Name = "Secondary-IGW-${var.secondary}"
        Environment = "Demo"
    }
}

resource "aws_route_table" "primary_rt"{
    provider = aws.primary
    vpc_id = aws_vpc.primary_vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.primary_igw.id
    }

    tags = {
        Name = "Primary-Route-Table"
        Environment = "Demo"
    }
}
resource "aws_route_table" "secondary_rt"{
    provider = aws.secondary
    vpc_id = aws_vpc.secondary_vpc.id

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.secondary_igw.id
    }

    tags = {
        Name = "Secondary-Route-Table"
        Environment = "Demo"
    }
}

resource "aws_route_table_association" "primary_rta"{
    provider = aws.primary
    subnet_id = aws_subnet.primary_subnet.id
    route_table_id = aws_route_table.primary_rt.id
    
}

resource "aws_route_table_association" "secondary_rta"{
    provider = aws.secondary
    subnet_id = aws_subnet.secondary_subnet.id
    route_table_id = aws_route_table.secondary_rt.id
    
}

resource "aws_vpc_peering_connection" "primary to secondary"{
    provider = aws.primary
    vpc_id = aws_vpc.primary_vpc.id
    peer_vpc_id = aws_vpc.secondary_vpc.id
    peer_region = var.secondary
    auto_accept = false

    tags = {
        Name = "Primary-to-Secondary-Peering"
        Environment = "Demo"
        Side = "Requester"
    }



}
resource "aws_vpc_peering_connection_accepter" "secondary_acceptor"{
    provider = aws.secondary
    vpc_peering_connection_id = aws_vpc_peering_connection.primary_to_secondary.id
    auto_accept = true

    tags = {
        Name = "Secondary-to-Primary-Peering"
        Environment = "Demo"
        Side = "Accepter"
    }

}
resource "aws_route" "primary_to_secondary"{
    provider = aws.primary
    route_table_id = aws_route_table.primary_rt.id
    destination_cidr_block = aws_vpc.secondary_vpc.cidr_block
    vpc_peering_connection_id = aws_vpc_peering_connection.primary_to_secondary.id

    depends_on = [aws_vpc_peering_connection_accepter.secondary_acceptor]
}

resource "aws_route" "secondary_to_primary"{
    provider = aws.secondary
    route_table_id = aws_route_table.secondary_rt.id
    destination_cidr_block = aws_vpc.primary_vpc.cidr_block
    vpc_peering_connection_id = aws_vpc_peering_connection.primary_to_secondary.id  

    depends_on = [aws_vpc_peering_connection_accepter.secondary_acceptor]
}


