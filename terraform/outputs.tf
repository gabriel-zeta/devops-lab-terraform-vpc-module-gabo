# TODO (Part 2): output "vpc_ids": a map of environment name to VPC id, built from the module outputs.

output "vpc_ids" {
  value = { for env, m in module.network : env => m.vpc_id }
}
