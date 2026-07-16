data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  az_count = max(var.subnet_public_count, var.subnet_private_count)
  azs      = slice(data.aws_availability_zones.available.names, 0, local.az_count)
}

# VPC name has no env suffix -- it's just a tag, not an AWS-enforced-unique resource.
resource "aws_vpc" "this" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "rtcai-listener-token-test"
  }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "rtcai-listener-token-test-dev"
  }
}

resource "aws_subnet" "public" {
  count                   = var.subnet_public_count
  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(aws_vpc.this.cidr_block, 8, count.index)
  availability_zone       = local.azs[count.index % length(local.azs)]
  map_public_ip_on_launch = true

  tags = {
    Name                                                  = "rtcai-listener-token-test-dev-public-${count.index}"
    "kubernetes.io/role/elb"                              = "1"
    "kubernetes.io/cluster/rtcai-listener-token-test-dev" = "shared"
  }
}

resource "aws_subnet" "private" {
  count             = var.subnet_private_count
  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(aws_vpc.this.cidr_block, 8, count.index + 100)
  availability_zone = local.azs[count.index % length(local.azs)]

  tags = {
    Name                                                  = "rtcai-listener-token-test-dev-private-${count.index}"
    "kubernetes.io/role/internal-elb"                     = "1"
    "kubernetes.io/cluster/rtcai-listener-token-test-dev" = "shared"
  }
}

resource "aws_eip" "nat" {
  count  = var.subnet_public_count > 0 ? 1 : 0
  domain = "vpc"

  tags = {
    Name = "rtcai-listener-token-test-dev-nat"
  }
}

# Single NAT gateway for cost efficiency; upgrade to one-per-AZ for production HA.
resource "aws_nat_gateway" "this" {
  count         = var.subnet_public_count > 0 ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "rtcai-listener-token-test-dev"
  }

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = {
    Name = "rtcai-listener-token-test-dev-public"
  }
}

resource "aws_route_table_association" "public" {
  count          = var.subnet_public_count
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this[0].id
  }

  tags = {
    Name = "rtcai-listener-token-test-dev-private"
  }
}

resource "aws_route_table_association" "private" {
  count          = var.subnet_private_count
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
