project = "anshu"
env     = "dev"
region  = "eu-west-2"
owner   = "platform-team"

vpc_cidr             = "10.0.0.0/16"
availability_zones   = ["eu-west-2a", "eu-west-2b"]
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
data_subnet_cidrs    = ["10.0.20.0/24", "10.0.21.0/24"]

api_image_tag     = "latest"
private_zone_name = "internal.anshu.local"

vpn_server_certificate_arn      = "arn:aws:acm:eu-west-2:235951409497:certificate/2a240395-610c-4d63-8117-ea14581da251"
vpn_client_root_certificate_arn = "arn:aws:acm:eu-west-2:235951409497:certificate/0499aede-eecd-4cb9-83da-637bce20f01c"
