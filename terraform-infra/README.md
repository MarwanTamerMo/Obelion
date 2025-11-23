# Terraform Infrastructure

This directory contains Terraform configuration files for managing infrastructure.

## Structure

- `main.tf` - Main Terraform configuration and provider settings
- `variables.tf` - Input variables for the Terraform configuration
- `outputs.tf` - Output values from the Terraform configuration
- `security-groups.tf` - Security group definitions
- `user-data-backend.sh` - Initialization script for backend instances
- `user-data-frontend.sh` - Initialization script for frontend instances

## Usage

1. Initialize Terraform:
   ```bash
   terraform init
   ```

2. Review the execution plan:
   ```bash
   terraform plan
   ```

3. Apply the configuration:
   ```bash
   terraform apply
   ```

4. Destroy resources when no longer needed:
   ```bash
   terraform destroy
   ```

## Requirements

- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- Proper IAM permissions for resource creation

## Variables

Configure variables in `terraform.tfvars` or pass them via command line:

```hcl
aws_region   = "us-east-1"
environment  = "dev"
project_name = "obelion"
```
