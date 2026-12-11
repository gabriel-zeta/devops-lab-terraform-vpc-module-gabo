# Submission

Fork URL: https://github.com/gabriel-zeta/devops-lab-terraform-vpc-module-gabo

## Files to commit

- [x] `terraform/` with your root module and `modules/network/`

## Questions

Answer in your own words. Where a question asks for output, paste it in a code block.

### Q1. Paste the plan for adding the `qa` environment. How many resources, which addresses? Then paste the plan for removing it again. Why is `for_each` over a map safer than `count` for this?

**Your answer:**

Adding one line (`qa = "10.30.0.0/16"`) to the environments map planned 9 new resources, all under `module.network["qa"]`: the VPC, the internet gateway, one public and one private subnet in each of the two zones, the public route table and its two associations. `dev` and `staging` were only refreshed, not changed.

Plan for adding `qa` (attributes trimmed):

```
module.network["dev"].aws_vpc.this: Refreshing state... [id=vpc-0d3cc17dfc3ef55bc]
module.network["staging"].aws_vpc.this: Refreshing state... [id=vpc-0cf5e37dfe952f0e2]

Terraform will perform the following actions:

  # module.network["qa"].aws_internet_gateway.this will be created
  # module.network["qa"].aws_route_table.public will be created
  # module.network["qa"].aws_route_table_association.public["us-east-1a"] will be created
  # module.network["qa"].aws_route_table_association.public["us-east-1b"] will be created
  # module.network["qa"].aws_subnet.private["us-east-1a"] will be created   (10.30.10.0/24)
  # module.network["qa"].aws_subnet.private["us-east-1b"] will be created   (10.30.11.0/24)
  # module.network["qa"].aws_subnet.public["us-east-1a"] will be created    (10.30.0.0/24)
  # module.network["qa"].aws_subnet.public["us-east-1b"] will be created    (10.30.1.0/24)
  # module.network["qa"].aws_vpc.this will be created                       (10.30.0.0/16)

Plan: 9 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  ~ vpc_ids = {
      + qa      = (known after apply)
        # (2 unchanged attributes hidden)
    }
```

Removing the line again planned to destroy exactly those 9 resources and nothing else:

```
  # module.network["qa"].aws_internet_gateway.this will be destroyed
  # (because module.network["qa"] is not in configuration)
  # module.network["qa"].aws_route_table.public will be destroyed
  # module.network["qa"].aws_route_table_association.public["us-east-1a"] will be destroyed
  # module.network["qa"].aws_route_table_association.public["us-east-1b"] will be destroyed
  # module.network["qa"].aws_subnet.private["us-east-1a"] will be destroyed
  # module.network["qa"].aws_subnet.private["us-east-1b"] will be destroyed
  # module.network["qa"].aws_subnet.public["us-east-1a"] will be destroyed
  # module.network["qa"].aws_subnet.public["us-east-1b"] will be destroyed
  # module.network["qa"].aws_vpc.this will be destroyed

Plan: 0 to add, 0 to change, 9 to destroy.

Apply complete! Resources: 0 added, 0 changed, 9 destroyed.
```

With `for_each` over a map, every environment is identified by its key (`["dev"]`, `["staging"]`, `["qa"]`), so adding or removing one key only touches that key. With a list and `count` the environments would be `[0]`, `[1]`, `[2]`: removing one from the start or the middle shifts the positions, and Terraform would want to change or rebuild the environments after it.

### Q2. You first wrote `count` for the subnets and then removed the first availability zone. What did the plan want to do to the other subnets, and why? How does `for_each` avoid it?

**Your answer:**

In the experiment I removed `us-east-1a` from the start of the list. The `count` version shifted everything one position: `[0]` changed from 1a to 1b, `[1]` from 1b to 1c, and `[2]` was destroyed because the index was out of range. `count` tracks resources by position, not by what they are. With real subnets, a new zone or CIDR forces a replacement, so the subnets (and any servers in them) would be destroyed and recreated. The `for_each` version only destroyed `["us-east-1a"]`, because each resource is tracked by its key and the others keep their address.

```
Terraform will perform the following actions:

  # terraform_data.by_count[0] will be updated in-place
  ~ resource "terraform_data" "by_count" {
        id     = "096ea2e6-6a63-d4ae-698f-5cbaf1d60a67"
      ~ input  = "us-east-1a" -> "us-east-1b"
      ~ output = "us-east-1a" -> (known after apply)
    }

  # terraform_data.by_count[1] will be updated in-place
  ~ resource "terraform_data" "by_count" {
        id     = "f6b927cd-387d-1433-c3cc-410513cd544e"
      ~ input  = "us-east-1b" -> "us-east-1c"
      ~ output = "us-east-1b" -> (known after apply)
    }

  # terraform_data.by_count[2] will be destroyed
  # (because index [2] is out of range for count)
  - resource "terraform_data" "by_count" {
      - id     = "8bbf7d81-ab97-dac3-862a-2b929b975d02" -> null
      - input  = "us-east-1c" -> null
      - output = "us-east-1c" -> null
    }

  # terraform_data.by_key["us-east-1a"] will be destroyed
  # (because key ["us-east-1a"] is not in for_each map)
  - resource "terraform_data" "by_key" {
      - id     = "bed057d7-d06c-4037-0c8a-f0a6b83b92df" -> null
      - input  = "us-east-1a" -> null
      - output = "us-east-1a" -> null
    }

Plan: 0 to add, 2 to change, 2 to destroy.
```

### Q3. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.

**Your answer:**

```
== The module ==
PASS  terraform/modules/network has main.tf, variables.tf and outputs.tf
PASS  variable name has a type and a description
PASS  variable cidr has a type and a description
PASS  variable az_count has a type and a description
PASS  variable enable_nat has a type and a description
PASS  validation blocks on name, cidr and az_count (at least 3)
PASS  enable_nat defaults to false
PASS  subnets use for_each (not count) and cidrsubnet()
PASS  the NAT gateway is conditional (count = var.enable_nat ...)
PASS  outputs: vpc_id, public_subnet_ids and private_subnet_ids
== The root configuration ==
PASS  the module is called once, with for_each over var.environments
PASS  terraform fmt -check is clean
PASS  terraform validate passes
PASS  a CIDR outside /16-/20 is rejected by your validation (try /8)
PASS  no state file, .terraform/ or tfvars committed
PASS  no AWS keys in the repository
== The networks in AWS ==
Your handle (from your IAM user name): gabriel
PASS  exactly two VPCs, for dev and staging (qa was added and removed again)
PASS  dev is 10.10.0.0/16 and staging is 10.20.0.0/16
PASS  dev: 2 public and 2 private subnets in 2 availability zones, all /24 inside the VPC
PASS  dev: the public subnets route to the internet gateway, the private ones do not
PASS  staging: 2 public and 2 private subnets in 2 availability zones, all /24 inside the VPC
PASS  staging: the public subnets route to the internet gateway, the private ones do not
PASS  no NAT Gateway exists (enable_nat is off)
== Terraform state ==
PASS  the state tracks both environments, and only those
PASS  terraform plan finds nothing to change

ALL CHECKS PASSED (25/25)
```

### Q4. **Tear down.** Paste the output of `./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.

**Your answer:**

```
Checking account 686699774218, region us-east-1
Your handle: gabriel
PASS  no VPC tagged lab=terraform-vpc-module and student=gabriel
PASS  no NAT Gateway tagged lab=terraform-vpc-module and student=gabriel (they bill every hour)
PASS  no Elastic IP tagged lab=terraform-vpc-module and student=gabriel
PASS  no internet gateway tagged lab=terraform-vpc-module and student=gabriel
PASS  no subnet tagged lab=terraform-vpc-module and student=gabriel
PASS  no state file left in terraform/

TEARDOWN VERIFIED (6/6) in account 686699774218
```
