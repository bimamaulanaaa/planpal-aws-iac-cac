# modules/network

Foundational VPC for PlanPal: one VPC, one Internet Gateway, one egress public subnet (hosting the NAT Gateway + its EIP), and the egress route table that sends `0.0.0.0/0` to the IGW. Per-env private subnets and their route tables live in the env stack and consume `nat_gateway_id` from this module.

## What it creates

| Resource | Purpose |
|---|---|
| `aws_vpc.this` | The VPC, with DNS hostnames/support toggled by inputs. |
| `aws_internet_gateway.this` | IGW attached to the VPC. |
| `aws_subnet.egress` | Small public subnet (e.g. /28) hosting the NAT Gateway. |
| `aws_eip.nat` | Elastic IP allocated to the NAT Gateway. |
| `aws_nat_gateway.this` | NAT Gateway in the egress subnet; consumed by private route tables in env stacks. |
| `aws_route_table.egress` + association | Public route table: `egress_route_cidr` -> IGW, associated to the egress subnet. |

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `vpc_name` | `string` | (required) | Full VPC name (caller composes). |
| `vpc_cidr` | `string` | `"10.0.0.0/16"` | CIDR block for the VPC. |
| `aws_region` | `string` | `"ap-southeast-3"` | AWS region; used to derive AZ name from `egress_subnet_az`. |
| `egress_subnet_cidr` | `string` | (required) | CIDR block for the egress public subnet. Keep small (e.g. /28). |
| `egress_subnet_az` | `string` | (required) | AZ suffix for the egress subnet (e.g. `"a"`, `"b"`). Becomes `"<aws_region><suffix>"`. |
| `egress_subnet_name` | `string` | (required) | Full name for the egress subnet. |
| `igw_name` | `string` | (required) | Full Internet Gateway name. |
| `nat_eip_name` | `string` | (required) | Full EIP (for NAT) name. |
| `nat_gateway_name` | `string` | (required) | Full NAT Gateway name. |
| `egress_route_table_name` | `string` | (required) | Full name for the egress route table. |
| `tags` | `map(string)` | `{}` | Extra tags merged onto every resource. |
| `enable_dns_hostnames` | `bool` | `true` | Enable DNS hostnames in the VPC. |
| `enable_dns_support` | `bool` | `true` | Enable DNS resolution in the VPC. |
| `map_public_ip_on_launch` | `bool` | `true` | Auto-assign a public IP on instance launch in the egress subnet. |
| `egress_subnet_tier` | `string` | `"public"` | Value of the `Tier` tag on the egress subnet. |
| `egress_route_cidr` | `string` | `"0.0.0.0/0"` | Destination CIDR for the egress route (egress subnet -> IGW). |

## Outputs

| Name | Description |
|---|---|
| `vpc_id` | VPC id. |
| `vpc_cidr_block` | VPC CIDR block. |
| `internet_gateway_id` | Internet Gateway id. |
| `nat_gateway_id` | NAT Gateway id (consumed by per-env private route tables). |
| `nat_eip_id` | Elastic IP id used by the NAT Gateway. |
| `egress_subnet_id` | Egress public subnet id (where the NAT Gateway lives). |
| `egress_route_table_id` | Egress route table id. |

## Example

```hcl
module "network" {
  source = "../../modules/network"

  vpc_name                = "planpal-shared-vpc"
  vpc_cidr                = "10.0.0.0/16"
  egress_subnet_cidr      = "10.0.0.0/28"
  egress_subnet_az        = "a"
  egress_subnet_name      = "planpal-shared-egress"
  igw_name                = "planpal-shared-igw"
  nat_eip_name            = "planpal-shared-nat-eip"
  nat_gateway_name        = "planpal-shared-nat"
  egress_route_table_name = "planpal-shared-egress-rt"
}
```
