# 🚀 E-commerce Infrastructure Automation | DevOps Assessment

[![Terraform](https://img.shields.io/badge/Terraform-1.6+-623CE4?style=flat-square&logo=terraform)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?style=flat-square&logo=amazon-aws)](https://aws.amazon.com/)
[![LocalStack](https://img.shields.io/badge/LocalStack-Testing-00D1B2?style=flat-square)](https://localstack.cloud/)
[![Docker](https://img.shields.io/badge/Docker-Container-2496ED?style=flat-square&logo=docker)](https://www.docker.com/)

> Complete IaC solution for deploying a production-ready e-commerce application with automated CI/CD pipelines, LocalStack testing, and cloud migration strategy.

**Stack:** Node.js Frontend • Laravel Backend • MySQL RDS • GitHub Actions • CloudWatch Monitoring

---

## 📋 Quick Overview

This repository demonstrates a complete DevOps automation solution including:

- **Infrastructure as Code** - Terraform scripts for AWS (EC2, RDS, VPC, Security Groups)
- **CI/CD Automation** - GitHub Actions for frontend (Docker) and backend (Laravel) deployments
- **Monitoring & Alerts** - CloudWatch metrics with CPU >50% email notifications
- **LocalStack Testing** - Cost-free local AWS emulation for rapid iteration
- **Migration Plan** - Detailed AWS→Azure migration strategy with minimal downtime

---

## 🏗️ Architecture

```
VPC (10.0.0.0/16)
├── Public Subnet (10.0.1.0/24)
│   ├── Frontend EC2 (t3.micro, Ubuntu 22.04) → Port 3001 (Uptime Kuma)
│   └── Backend EC2 (t3.micro, Ubuntu 22.04) → Port 8000 (Laravel)
└── Private Subnets (10.0.10.0/24, 10.0.11.0/24)
    └── RDS MySQL 8.0 (db.t3.micro, no public access)
```

---

## 📁 Repository Structure

```
.
├── terraform-infra/              # Task A: Infrastructure
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── security-groups.tf
│   ├── user-data-frontend.sh
│   └── user-data-backend.sh
├── frontend-repo/                # Task B: Frontend CI/CD
│   ├── .github/workflows/deploy.yml
│   ├── docker-compose.yml
│   └── deploy.sh
├── backend-repo/                 # Task B: Backend CI/CD
│   ├── .github/workflows/deploy.yml
│   └── deploy.sh
└── README.md
```

---

## ⚡ Quick Start

```bash
# 1. Start LocalStack (local AWS testing)
docker run -d -p 4566:4566 localstack/localstack

# 2. Deploy infrastructure
cd terraform-infra
terraform init
terraform apply -var="alert_email=your@email.com" -auto-approve

# 3. View outputs
terraform output
```

**For production AWS:** Remove LocalStack endpoints from `main.tf` provider block.

---

## 🔧 Task A: Infrastructure Provisioning

### Objective
Create AWS infrastructure: 2 EC2 instances + 1 private RDS MySQL using Terraform.

### Key Implementation Snippets

**VPC & Networking** (`main.tf`)
```hcl
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  tags = { Name = "ecommerce-vpc" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true
}

resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.10.0/24"
  availability_zone = "${var.aws_region}a"
}
```

**EC2 Instances**
```hcl
locals {
  ubuntu_ami = "ami-00000000000000000"  # Dummy for LocalStack
}

resource "aws_instance" "frontend" {
  ami           = local.ubuntu_ami
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.frontend.id]

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  user_data = file("${path.module}/user-data-frontend.sh")
  tags = { Name = "ecommerce-frontend" }
}
```

**RDS MySQL (Private)**
```hcl
resource "aws_db_instance" "mysql" {
  identifier             = "ecommerce-mysql"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = var.db_name
  username               = var.db_username
  password               = var.db_password
  publicly_accessible    = false  # ← No internet exposure
  vpc_security_group_ids = [aws_security_group.rds.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name
  skip_final_snapshot    = true
}
```

**Security Groups** (`security-groups.tf`)
```hcl
# RDS - Only accessible from backend
resource "aws_security_group" "rds" {
  name   = "ecommerce-rds-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
    description     = "MySQL from backend only"
  }
}
```

**User Data Script** (`user-data-frontend.sh`)
```bash
#!/bin/bash
apt-get update && apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sh
apt-get install -y docker-compose-plugin
systemctl enable docker && systemctl start docker
usermod -aG docker ubuntu

# Install CloudWatch agent
wget https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb
dpkg -i -E ./amazon-cloudwatch-agent.deb

mkdir -p /opt/frontend && chown ubuntu:ubuntu /opt/frontend
```

---

## 🚀 Task B: CI/CD & Deployment Automation

### 1. Frontend Deployment (Docker + Uptime Kuma)

**GitHub Actions** (`.github/workflows/deploy.yml`)
```yaml
name: Deploy Frontend

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Build
        run: echo "Building at $(date)"

      - name: Deploy to EC2
        env:
          PRIVATE_KEY: ${{ secrets.EC2_SSH_PRIVATE_KEY }}
          HOST: ${{ secrets.FRONTEND_HOST }}
        run: |
          mkdir -p ~/.ssh
          echo "$PRIVATE_KEY" > ~/.ssh/id_rsa
          chmod 600 ~/.ssh/id_rsa
          ssh-keyscan -H $HOST >> ~/.ssh/known_hosts

          scp docker-compose.yml deploy.sh ubuntu@$HOST:/opt/frontend/
          ssh ubuntu@$HOST 'bash /opt/frontend/deploy.sh'
```

**Docker Compose** (`docker-compose.yml`)
```yaml
version: '3.8'
services:
  uptime-kuma:
    image: louislam/uptime-kuma:latest
    restart: unless-stopped
    ports:
      - "3001:3001"
    volumes:
      - uptime-kuma-data:/app/data

volumes:
  uptime-kuma-data:
```

**Deployment Script** (`deploy.sh`)
```bash
#!/bin/bash
set -e
cd /opt/frontend
docker compose pull
docker compose down
docker compose up -d
echo "Deployed at $(date)"
```

### 2. Backend Deployment (Laravel + Auto Migrations)

**GitHub Actions** (`.github/workflows/deploy.yml`)
```yaml
name: Deploy Backend

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Deploy to EC2
        env:
          PRIVATE_KEY: ${{ secrets.EC2_SSH_PRIVATE_KEY }}
          HOST: ${{ secrets.BACKEND_HOST }}
          DB_HOST: ${{ secrets.DB_HOST }}
          DB_NAME: ${{ secrets.DB_NAME }}
          DB_USER: ${{ secrets.DB_USER }}
          DB_PASS: ${{ secrets.DB_PASS }}
        run: |
          mkdir -p ~/.ssh
          echo "$PRIVATE_KEY" > ~/.ssh/id_rsa
          chmod 600 ~/.ssh/id_rsa
          ssh-keyscan -H $HOST >> ~/.ssh/known_hosts

          scp deploy.sh ubuntu@$HOST:/tmp/
          ssh ubuntu@$HOST "DB_HOST=$DB_HOST DB_NAME=$DB_NAME DB_USER=$DB_USER DB_PASS=$DB_PASS bash /tmp/deploy.sh"
```

**Backend Deploy Script** (`deploy.sh`)
```bash
#!/bin/bash
set -e
APP_DIR="/var/www/backend"
cd $APP_DIR

# Pull latest code
git fetch origin && git reset --hard origin/main

# Install dependencies
composer install --no-dev --optimize-autoloader

# Update database credentials
sed -i "s/DB_HOST=.*/DB_HOST=$DB_HOST/" .env
sed -i "s/DB_DATABASE=.*/DB_DATABASE=$DB_NAME/" .env
sed -i "s/DB_USERNAME=.*/DB_USERNAME=$DB_USER/" .env
sed -i "s/DB_PASSWORD=.*/DB_PASSWORD=$DB_PASS/" .env

# Run migrations automatically
php artisan migrate --force

# Optimize
php artisan config:cache
php artisan route:cache

# Restart services
sudo systemctl restart php8.2-fpm nginx

echo "Backend deployed with migrations at $(date)"
```

### 3. CPU Monitoring & Alerts

**CloudWatch Alarm** (`main.tf`)
```hcl
resource "aws_sns_topic" "cpu_alerts" {
  name = "ecommerce-cpu-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.cpu_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_metric_alarm" "frontend_cpu" {
  alarm_name          = "frontend-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 50  # Alert when >50%
  alarm_actions       = [aws_sns_topic.cpu_alerts.arn]

  dimensions = {
    InstanceId = aws_instance.frontend.id
  }
}
```

**Required GitHub Secrets:**
```
EC2_SSH_PRIVATE_KEY  → SSH private key for EC2
FRONTEND_HOST        → Frontend public IP
BACKEND_HOST         → Backend public IP
DB_HOST              → RDS endpoint
DB_NAME              → ecommerce
DB_USER              → admin
DB_PASS              → Your DB password
```

---

## 🌍 Task C: AWS to Azure Migration Strategy

### Objective
Migrate entire infrastructure to Azure with **< 30 minutes downtime**.

### Migration Timeline

```
Phase 1: Planning (Week 1)
├─ Resource inventory & dependency mapping
├─ Azure account setup & service mapping
└─ Data volume calculation

Phase 2: Infrastructure (Week 1-2)
├─ Provision Azure VMs (B1s) + Azure Database for MySQL
├─ Configure VNets, NSGs, and networking
└─ Deploy applications and test functionality

Phase 3: Data Migration (Week 2)
├─ Database: Azure DMS for online migration (2-4 hours)
├─ Assets: AzCopy from S3 to Blob Storage (1-8 hours)
└─ Continuous replication during testing

Phase 4: Testing (Week 2-3)
├─ Functional, load, and performance testing
├─ Compare metrics: Azure vs AWS
└─ Final sync rehearsal

Phase 5: Cutover (Weekend - 2 AM)
├─ Enable read-only on AWS RDS
├─ Final database sync (5-10 min)
├─ Update DNS to Azure IPs (5 min)
└─ Monitor for 48 hours before decommissioning AWS
```

### Service Mapping

| AWS Service | Azure Equivalent | Notes |
|-------------|------------------|-------|
| EC2 (t3.micro) | Azure VM (B1s) | 1 vCPU, 1GB RAM, 8GB disk |
| RDS MySQL 8.0 | Azure Database for MySQL | Basic tier |
| VPC | Virtual Network (VNet) | Same CIDR: 10.0.0.0/16 |
| Security Groups | Network Security Groups (NSGs) | Same rules |
| S3 | Azure Blob Storage | Hot tier |
| CloudWatch | Azure Monitor | Metrics + alerts |

### Key Migration Steps

**1. Database Migration (Azure DMS)**
```bash
# Create DMS instance
az dms create --resource-group ecommerce-rg --name ecommerce-dms --location eastus

# Online migration: Initial sync → Continuous replication → Final cutover
# Downtime: 5-10 minutes (final sync only)
```

**2. Asset Migration (AzCopy)**
```bash
# Transfer S3 → Azure Blob Storage
azcopy copy \
  "https://s3.amazonaws.com/ecommerce-assets/*" \
  "https://ecommercestorage.blob.core.windows.net/assets" \
  --recursive --s3-max-connections 200

# Time estimate: 10GB = 1 hour, 100GB = 6-8 hours
```

**3. DNS Cutover**
```bash
# Update Route53 to point to Azure IPs
aws route53 change-resource-record-sets \
  --hosted-zone-id Z123456 \
  --change-batch '{"Changes": [{
    "Action": "UPSERT",
    "ResourceRecordSet": {
      "Name": "app.ecommerce.com",
      "Type": "A",
      "TTL": 60,
      "ResourceRecords": [{"Value": "azure-frontend-ip"}]
    }
  }]}'
```

### Downtime Minimization Strategy

- **Blue-Green Approach**: Run both AWS and Azure in parallel
- **Azure DMS**: Online migration with continuous replication
- **DNS with low TTL**: 300 seconds for quick propagation
- **Rollback plan**: Keep AWS running for 48 hours post-cutover

**Expected Downtime: 5-30 minutes** (depending on final database sync)

### Critical Considerations

✅ Test migration on staging environment first  
✅ Verify data integrity (row counts, checksums)  
✅ Update all connection strings in applications  
✅ Configure Azure Monitor alerts before cutover  
✅ Brief team on rollback procedures  
✅ Schedule during low-traffic window (2 AM Sunday)

---

## 🧪 LocalStack Testing

LocalStack emulates AWS services locally for cost-free testing.

```bash
# Start LocalStack
docker run -d -p 4566:4566 localstack/localstack

# Verify
docker exec localstack awslocal ec2 describe-instances

# Deploy (same Terraform code!)
terraform apply -var="alert_email=test@example.com"
```

**Benefits:** ✅ Zero AWS costs • ✅ Fast iteration • ✅ Offline development • ✅ CI integration

**Limitations:** RDS is mocked (basic features only), some advanced CloudWatch metrics unavailable.

---

## 🎯 Production Deployment

```bash
# 1. Configure AWS credentials
aws configure

# 2. Update main.tf: Remove LocalStack endpoints from provider block
# Delete or comment out: endpoints { ec2 = "http://localhost:4566" ... }

# 3. Deploy
terraform init
terraform plan -var="alert_email=ops@company.com"
terraform apply -var="alert_email=ops@company.com"

# 4. Add GitHub Secrets to both repos (see Task B section)

# 5. Push code → Automatic deployment via GitHub Actions
```

---

## 🔒 Security Best Practices

- ✅ RDS in private subnets (no internet access)
- ✅ Security groups with least-privilege rules
- ✅ SSH keys stored as GitHub encrypted secrets
- ✅ Database credentials via environment variables
- ⚠️ **Recommended:** Use AWS Secrets Manager for production
- ⚠️ **Recommended:** Enable MFA on AWS account
- ⚠️ **Recommended:** Implement bastion host instead of direct SSH

---

## 📊 Monitoring

**Access CloudWatch Metrics:**
```
AWS Console → CloudWatch → Metrics → AWS/EC2 → Per-Instance Metrics
```

**Email Alert Example:**
```
ALARM: "frontend-high-cpu" in US East (N. Virginia)
State: OK → ALARM
Reason: CPUUtilization > 50% for 10 minutes
Timestamp: 2025-01-15 14:30 UTC
```

---

## 🛠️ Troubleshooting

**Issue: AMI not found in LocalStack**
```hcl
# Use dummy AMI ID
locals { ubuntu_ami = "ami-00000000000000000" }
resource "aws_instance" "frontend" {
  ami = local.ubuntu_ami  # Not data.aws_ami.ubuntu.id
}
```

**Issue: SSH connection failed**
- Verify security group allows port 22
- Check EC2 has public IP
- Ensure SSH key matches GitHub secret format

**Issue: Laravel migrations fail**
```bash
# SSH to backend and debug
ssh ubuntu@backend-ip
cd /var/www/backend
php artisan migrate --pretend  # See SQL
php artisan config:clear
php artisan migrate --force
```

---

## 📈 Improvements for Production

| Enhancement | Benefit | Priority |
|-------------|---------|----------|
| Multi-AZ RDS | High availability | High |
| Application Load Balancer | Traffic distribution | High |
| Auto Scaling Groups | Handle traffic spikes | Medium |
| CloudFront CDN | Faster asset delivery | Medium |
| AWS Secrets Manager | Secure credential storage | High |
| Bastion Host | Secure SSH access | High |
| Blue-Green Deployments | Zero-downtime releases | Medium |

---

## 📞 Contact

**Developed by:** Marwan Abdelmoneim  
**Role:** DevOps Engineer | AWS & Cloud Infrastructure Junior  
**Email:** marwan-tamer@ieee-zsb.org
**LinkedIn:** [linkedin.com/in/marwan-tamer-abdelmoneim](www.linkedin.com/in/marwan-tamer-abdelmoneim)

---

<div align="center">

**Made with ☕ for DevOps Excellence**

[![Terraform](https://img.shields.io/badge/Terraform-IaC-623CE4?style=for-the-badge&logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?style=for-the-badge&logo=amazon-aws&logoColor=white)](https://aws.amazon.com/)
[![Docker](https://img.shields.io/badge/Docker-Container-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)

</div>
