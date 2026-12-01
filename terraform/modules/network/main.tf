# Example (done for you): the zones, the VPC and its internet gateway. They use the inputs
# var.cidr, var.name and var.az_count, so write variables.tf first.
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs  = slice(data.aws_availability_zones.available.names, 0, var.az_count) # the first az_count zones
  tags = { Environment = var.name }
}

resource "aws_vpc" "this" {
  cidr_block           = var.cidr
  enable_dns_hostnames = true
  tags                 = merge(local.tags, { Name = var.name })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${var.name}-igw" })
}

# TODO (Part 1): the rest of the network module (delete this TODO block when you are done).
#   Use aws_vpc.this.id, aws_internet_gateway.this.id and local.azs, like the example above.
#   - public subnets: one per zone, for_each over the zone names (NOT count), /24s from cidrsubnet()
#   - private subnets: one per zone, for_each, other /24s
#   - one public route table (0.0.0.0/0 -> internet gateway) with associations
#   - ONLY when var.enable_nat is true: an Elastic IP, a NAT Gateway in the first public subnet, a private
#     route table (0.0.0.0/0 -> NAT) and its associations. Use count = var.enable_nat ? 1 : 0.
#     (A NAT Gateway costs money every hour: the default is off.)
#   - tag everything Name = "${var.name}-..." and Environment = var.name
