terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }

  backend "s3" {
    bucket         = "anshu-eu-west-2-terraform-state"
    key            = "environments/prototype/terraform.tfstate"
    region         = "eu-west-2"
    dynamodb_table = "anshu-terraform-locks"
    encrypt        = true
  }
}
