 
terraform {
  backend "s3" {
    bucket         = "particle41-devops-terraform-state"
    key            = "simple-time-service/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}
