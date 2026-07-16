module "vpc" {
  source = "./modules/vpc"

  name                 = local.name
  vpc_cidr             = var.vpc_cidr
  public_subnet_count  = var.subnet_public_count
  private_subnet_count = var.subnet_private_count
  tags                 = local.tags
}
