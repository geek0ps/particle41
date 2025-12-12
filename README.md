# SimpleTimeService - DevOps Challenge Task

A production-ready microservice that returns the current timestamp and visitor IP address, deployed on AWS ECS Fargate using Infrastructure as Code (Terraform).

## Project Overview

This project implements a complete DevOps solution consisting of:

1. **SimpleTimeService**: A lightweight Python Flask microservice that returns JSON with timestamp and visitor IP
2. **Docker Container**: Optimized container image running as non-root user
3. **AWS Infrastructure**: Complete Terraform-managed infrastructure including:
   - VPC with public and private subnets across 2 availability zones
   - ECS Fargate cluster for serverless container hosting
   - Application Load Balancer for high availability
   - Security groups and IAM roles following AWS best practices

## Repository Structure

```
.
├── app/                    # Application source code
│   ├── app.py             # Flask application
│   ├── requirements.txt   # Python dependencies
│   └── Dockerfile         # Container definition
├── terraform/             # Infrastructure as Code
│   ├── main.tf           # Main infrastructure resources
│   ├── variables.tf      # Variable definitions
│   ├── outputs.tf        # Output values
│   ├── versions.tf       # Terraform and provider versions
│   ├── backend.tf        # Remote backend configuration (S3 + DynamoDB)
│   ├── data.tf           # Data sources
│   ├── locals.tf         # Local values and common tags
│   └── terraform.tfvars.example  # Example configuration
├── .github/
│   └── workflows/
│       └── build-and-push.yml  # CI/CD pipeline
├── .gitignore            # Git ignore rules
├── .dockerignore         # Docker ignore rules
└── README.md             # This file
```

## Prerequisites

### For Local Development and Container Building

- **Docker**: [Install Docker](https://docs.docker.com/get-docker/)
- **Python 3.11+** (optional, for local testing): [Install Python](https://www.python.org/downloads/)
- **Git**: [Install Git](https://git-scm.com/downloads)

### For AWS Infrastructure Deployment

- **Terraform >= 1.5.0**: [Install Terraform](https://developer.hashicorp.com/terraform/downloads)
- **AWS CLI**: [Install AWS CLI](https://aws.amazon.com/cli/)
- **AWS Account** with appropriate permissions
- **Docker Hub Account** (or another container registry) for publishing images

## Task 1: Building and Running the Container

### Step 1: Build the Docker Image

Navigate to the project root directory and build the container:

```bash
cd particle41
docker build -t simple-time-service:latest -f app/Dockerfile ./app
```

**Note**: The build context is `./app` directory, which contains `app.py` and `requirements.txt`.

### Step 2: Run the Container Locally

```bash
docker run -d -p 8080:8080 --name simple-time-service simple-time-service:latest
```

### Step 3: Test the Application

```bash
# Test the main endpoint
curl http://localhost:8080/

# Expected response:
# {"timestamp": "2024-01-15T10:30:45.123456Z", "ip": "172.17.0.1"}

# Test health check endpoint
curl http://localhost:8080/health
```

### Container Features

- ✅ Runs as non-root user (`appuser`)
- ✅ Uses Python 3.11 slim image for minimal size
- ✅ Production-ready WSGI server (Gunicorn)
- ✅ Health check endpoint for load balancer integration
- ✅ Proper IP detection behind aws load balancers

## Task 2: Deploying Infrastructure to AWS

### Step 1: Configure AWS Credentials

Configure your AWS credentials using one of these methods:

**Option A: AWS CLI Configuration**
```bash
aws configure
```
Enter your AWS Access Key ID, Secret Access Key, region, and output format.

**Option B: Environment Variables**
```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"
```

**Option C: AWS Credentials File**
Create `~/.aws/credentials`:
```ini
[default]
aws_access_key_id = your-access-key
aws_secret_access_key = your-secret-key
```

**Option D: IAM Role** (if running on EC2/ECS)

For more information, see [AWS Credentials Documentation](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html).

### Step 2: Set Up Terraform S3 Backend (Required)

The repository is configured to use S3 backend for remote state storage. You need to set this up before initializing Terraform.

**Create S3 Bucket and DynamoDB for State Backend**

1. Create an S3 bucket (must be globally unique):
```bash
aws s3 mb s3://your-terraform-state-bucket --region us-east-1
aws s3api put-bucket-versioning --bucket your-terraform-state-bucket --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket your-terraform-state-bucket --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
```

2. Create DynamoDB table for state locking:
```bash
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```

### Step 3: Initialize Terraform

After setting up the backend, initialize Terraform:

```bash
cd terraform
terraform init
```

**Note**: If you're migrating from local state, use:
```bash
terraform init -migrate-state
```

This will download providers and modules, and configure the S3 backend.

### Step 4: Configure Variables

Copy the example variables file and customize it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and update at minimum:

```hcl
# Container image (using public GitHub Container Registry)
container_image = "ghcr.io/geek0ps/particle41:latest"

# Optionally customize other values
aws_region = "us-east-1"
project_name = "simple-time-service"
environment = "dev"
```

**Note**: The default image is `ghcr.io/geek0ps/particle41:latest` which is a public image. No additional configuration needed for public GHCR images.

### Step 5: Review Infrastructure Plan

Preview what Terraform will create:

```bash
terraform plan
```

Review the plan carefully. It should show:
- VPC with 2 public and 2 private subnets
- NAT Gateways (one per AZ)
- Application Load Balancer
- ECS Fargate cluster
- ECS service and task definition
- Security groups
- IAM roles
- CloudWatch log group

### Step 6: Deploy Infrastructure

Apply the Terraform configuration:

```bash
terraform apply
```

Type `yes` when prompted to confirm the deployment.

**Note**: This will create AWS resources that incur costs. Make sure to clean up when done (see Cleanup section below).

### Step 7: Access the Application

After deployment completes, Terraform will output the application URL:

```bash
terraform output application_url
```

Or check the outputs:

```bash
terraform output
```

Access the application:

```bash
# Get the ALB DNS name
ALB_DNS=$(terraform output -raw alb_dns_name)

# Test the application
curl http://$ALB_DNS/

# Expected response:
# {"timestamp": "2024-01-15T10:30:45.123456Z", "ip": "<your-public-ip>"}
```

### Infrastructure Architecture

The deployed infrastructure includes:

- **VPC**: 10.0.0.0/16 CIDR block
- **Public Subnets**: 10.0.1.0/24, 10.0.2.0/24 (in 2 AZs)
- **Private Subnets**: 10.0.11.0/24, 10.0.12.0/24 (in 2 AZs)
- **NAT Gateways**: One per availability zone for high availability
- **Application Load Balancer**: Internet-facing, in public subnets
- **ECS Fargate**: Tasks running in private subnets only
- **Security Groups**: Properly configured for ALB → ECS communication
- **CloudWatch Logs**: Centralized logging for container logs

## Cleanup

**IMPORTANT**: Clean up resources to avoid ongoing charges.

### Destroy Infrastructure

```bash
cd terraform
terraform destroy
```

Type `yes` when prompted. This will remove all AWS resources created by Terraform.

### Remove Container Image (Optional)

If you want to remove the container image from Docker Hub:

```bash
# Docker Hub doesn't provide CLI delete, use web interface
# Or use Docker Hub API
```

## Verification Checklist

### Task 1 Verification

- [ ] Container builds successfully with `docker build`
- [ ] Container runs with `docker run`
- [ ] Application returns correct JSON response
- [ ] Container runs as non-root user (verify with `docker exec`)
- [ ] Image is published to public registry

### Task 2 Verification

- [ ] Terraform plan shows expected resources
- [ ] Terraform apply completes successfully
- [ ] Application is accessible via ALB DNS name
- [ ] Application returns correct JSON with timestamp and IP
- [ ] ECS tasks are running in private subnets
- [ ] ALB is in public subnets
- [ ] Health checks are passing

## Troubleshooting

### Container Issues

**Container won't start:**
- Check logs: `docker logs simple-time-service`
- Verify port 8080 is not in use: `lsof -i :8080`

**Application not responding:**
- Verify container is running: `docker ps`
- Check application logs: `docker logs simple-time-service`

### Terraform Issues

**Authentication errors:**
- Verify AWS credentials: `aws sts get-caller-identity`
- Check IAM permissions (need VPC, ECS, EC2, IAM, CloudWatch permissions)

**Module download errors:**
- Run `terraform init` again
- Check internet connectivity

**Resource creation failures:**
- Check AWS service quotas/limits
- Verify you have permissions for all required services
- Review CloudWatch logs for ECS tasks

## CI/CD Pipeline (GitHub Actions)

This repository includes a GitHub Actions workflow that automatically builds and pushes the Docker image to GitHub Container Registry (ghcr.io).

### How It Works

The workflow (`.github/workflows/build-and-push.yml`) automatically:
- Builds the Docker image on push to main/master branch
- Builds the Docker image on pull requests (without pushing)
- Pushes to GitHub Container Registry on pushes to main/master
- Supports semantic versioning tags (e.g., `v1.0.0`)
- Builds multi-architecture images (amd64 and arm64)
- Uses Docker layer caching for faster builds

### Using GitHub Container Registry Images

After the workflow runs successfully, your image will be available at:
```
ghcr.io/<your-github-username>/<repository-name>:latest
```

**To use the image in Terraform:**

1. Update `terraform/terraform.tfvars`:
```hcl
container_image = "ghcr.io/your-username/particle41:latest"
```

2. If the repository is private, you'll need to authenticate:
```bash
echo $GITHUB_TOKEN | docker login ghcr.io -u USERNAME --password-stdin
```

**For ECS to pull from private GitHub Container Registry:**

1. Create a GitHub Personal Access Token with `read:packages` permission
2. Store it in AWS Secrets Manager or use ECR instead (simpler for AWS)

**Note**: For public repositories, images are publicly accessible. For private repositories, authentication is required.

### Manual Workflow Trigger

You can also manually trigger the workflow from the GitHub Actions tab in your repository.

## Terraform Code Organization

The Terraform code follows best practices with a modular structure:

- **`main.tf`**: Core infrastructure resources (VPC, ECS, ALB, etc.)
- **`variables.tf`**: Input variable definitions
- **`outputs.tf`**: Output values for accessing resources
- **`versions.tf`**: Terraform and provider version constraints
- **`backend.tf`**: Remote backend configuration (S3 + DynamoDB) - Extra Credit!
- **`data.tf`**: Data sources (availability zones, AWS account info)
- **`locals.tf`**: Local values, common tags, and computed values
