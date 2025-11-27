# ECS Fargate Deployment with Terraform

A minimal, production-ready infrastructure-as-code setup for deploying a Node.js Docker application on AWS ECS Fargate with an Application Load Balancer.

## 📋 Table of Contents

- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Configuration](#configuration)
- [Deployment](#deployment)
- [Accessing Your Application](#accessing-your-application)
- [Monitoring & Troubleshooting](#monitoring--troubleshooting)
- [Cost Optimization](#cost-optimization)
- [Cleanup](#cleanup)

## 🏗️ Architecture

```
┌────────────────────────────────────────────────────────────────┐
│                    AWS VPC (10.0.0.0/16)                       │
├────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │         Public Subnets (ALB + ECS Tasks)                 │  │
│  │  ┌────────────────────────────────────────────────────┐  │  │
│  │  │   Application Load Balancer (Port 80)              │  │  │
│  │  │   - Distributes traffic to ECS tasks               │  │  │
│  │  │   - Routes requests from internet                  │  │  │
│  │  └────────────────────────────────────────────────────┘  │  │
│  │                                                            │  │
│  │  ┌────────────────────────────────────────────────────┐  │  │
│  │  │  ECS Fargate Tasks (256 CPU, 512 MB Memory)       │  │  │
│  │  │  - Docker container running Node.js app            │  │  │
│  │  │  - Spread across 2 availability zones              │  │  │
│  │  │  - Public IPs for ECR image pulling                │  │  │
│  │  │  - Listening on port 3000                          │  │  │
│  │  └────────────────────────────────────────────────────┘  │  │
│  │                                                            │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Private Subnets (Currently unused, for future use)     │  │
│  │  - Available for databases, cache, etc.                 │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
└────────────────────────────────────────────────────────────────┘
         ↑ Internet Gateway
         │
    ┌────┴──────┐
    │  Internet  │
    └────────────┘
```

### Key Components

- **VPC**: Custom VPC with public and private subnets across 2 availability zones
- **Internet Gateway**: Enables internet connectivity for public subnets
- **Application Load Balancer**: Distributes incoming traffic across ECS tasks
- **ECS Cluster**: Orchestrates containerized workloads
- **Fargate Tasks**: Serverless container execution with 256 CPU and 512 MB memory
- **Security Groups**: Control inbound/outbound traffic
- **CloudWatch Logs**: Centralized logging for container output
- **IAM Roles**: Secure access to AWS services

## ✅ Prerequisites

1. **AWS Account** with appropriate permissions
2. **Terraform** (version >= 1.0)
   - Install from https://www.terraform.io/downloads.html
3. **AWS CLI** (version 2)
   - Install from https://aws.amazon.com/cli/
4. **Docker** (for building and pushing images)
   - Install from https://www.docker.com/
5. **Git** (for version control)
6. **AWS Credentials** configured locally
   ```bash
   aws configure
   ```

## 🚀 Quick Start

### Step 1: Clone the Repository

```bash
git clone https://github.com/yourusername/ecs-fargate-deployment.git
cd ecs-fargate-deployment
```

### Step 2: Build and Push Docker Image to ECR

First, create an ECR repository:

```bash
aws ecr create-repository --repository-name todoapp --region us-east-1
```

Build the Docker image:

```bash
docker build -t 505285757529.dkr.ecr.us-east-1.amazonaws.com/todoapp:latest .
```

Push to ECR:

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 505285757529.dkr.ecr.us-east-1.amazonaws.com
docker push 505285757529.dkr.ecr.us-east-1.amazonaws.com/todoapp:latest
```

### Step 3: Create Terraform Configuration

Create `terraform.tfvars`:

```hcl
container_image = "505285757529.dkr.ecr.us-east-1.amazonaws.com/todoapp:latest"
aws_region      = "us-east-1"
app_name        = "docker-nodejs"
```

### Step 4: Initialize and Deploy

```bash
# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Deploy infrastructure
terraform apply
```

### Step 5: Access Your Application

Once deployment completes, get the ALB DNS name:

```bash
terraform output load_balancer_dns
```

Open in browser: `http://<load_balancer_dns>`

## 📁 Project Structure

```
.
├── main.tf                      # Main infrastructure resources
├── variables.tf                 # Input variables and defaults
├── outputs.tf                   # Output values (ALB DNS, etc.)
├── terraform.tfvars             # Your configuration values
├── terraform.tfvars.example     # Example configuration template
├── Dockerfile                   # Docker image definition
├── package.json                 # Node.js dependencies
├── src/
│   ├── index.js                 # Express app entry point
│   ├── routes/                  # API route handlers
│   ├── persistence/             # Database layer (SQLite/PostgreSQL)
│   └── static/                  # Frontend HTML/CSS/JS
├── spec/                        # Test specifications
└── README.md                    # This file
```

## ⚙️ Configuration

### Variables (`variables.tf`)

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region for deployment | `us-east-1` |
| `app_name` | Application name (used for resource naming) | `docker-nodejs` |
| `vpc_cidr` | VPC CIDR block | `10.0.0.0/16` |
| `container_image` | Docker image URI (ECR or Docker Hub) | **Required** |
| `container_port` | Container port | `3000` |
| `task_cpu` | CPU units (256, 512, 1024, 2048, 4096) | `256` |
| `task_memory` | Memory in MB | `512` |
| `desired_count` | Number of tasks to run | `1` |
| `log_retention_days` | CloudWatch log retention | `7` |

### Example: Using Docker Hub Image

```hcl
container_image = "yourusername/todoapp:latest"
```

### Example: Using ECR Image

```hcl
container_image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/todoapp:latest"
```

## 🚢 Deployment

### Full Deployment

```bash
terraform apply
```

### Update Application (New Docker Image)

1. Build and push new Docker image:
   ```bash
   docker build -t 505285757529.dkr.ecr.us-east-1.amazonaws.com/todoapp:v2 .
   docker push 505285757529.dkr.ecr.us-east-1.amazonaws.com/todoapp:v2
   ```

2. Update `terraform.tfvars`:
   ```hcl
   container_image = "505285757529.dkr.ecr.us-east-1.amazonaws.com/todoapp:v2"
   ```

3. Apply changes:
   ```bash
   terraform apply
   ```

### Scale Up/Down

Modify `desired_count` in `terraform.tfvars`:

```hcl
desired_count = 3  # Run 3 tasks instead of 1
terraform apply
```

## 🌐 Accessing Your Application

### Via ALB (Recommended)

```bash
curl http://docker-nodejs-alb-xxxxxxxxxx.us-east-1.elb.amazonaws.com
```

Or open in your browser:
```
http://docker-nodejs-alb-xxxxxxxxxx.us-east-1.elb.amazonaws.com
```

### Get ALB DNS Name

```bash
aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `docker-nodejs`)].DNSName' --output text
```

Or via Terraform output:

```bash
terraform output load_balancer_dns
```

## 📊 Monitoring & Troubleshooting

### View Application Logs

```bash
# Stream logs in real-time
aws logs tail /ecs/docker-nodejs --follow

# View last 100 lines
aws logs tail /ecs/docker-nodejs --max-items 100
```

### Check ECS Service Status

```bash
aws ecs describe-services \
  --cluster docker-nodejs-cluster \
  --services docker-nodejs-service \
  --query 'services[0].{Status:status,RunningCount:runningCount,PendingCount:pendingCount,DesiredCount:desiredCount}'
```

### Check Task Status

```bash
# List all tasks
aws ecs list-tasks --cluster docker-nodejs-cluster

# Describe a specific task
aws ecs describe-tasks \
  --cluster docker-nodejs-cluster \
  --tasks <task-arn> \
  --query 'tasks[0].{Status:lastStatus,Image:containerInstanceArn}'
```

### Check ALB Target Health

```bash
aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw target_group_arn) \
  --query 'TargetHealthDescriptions[*].{IpAddress:Target.Id,State:TargetHealth.State,Reason:TargetHealth.Reason}'
```

### Common Issues

#### Tasks Won't Start (Stuck in PENDING)

**Cause**: Image can't be pulled from ECR
- **Solution**: Ensure tasks have internet access and ECR credentials are configured

```bash
# Check task logs
aws logs tail /ecs/docker-nodejs --follow
```

#### 503 Service Unavailable

**Cause**: No healthy targets in load balancer
- **Solution**: Wait 1-2 minutes for health checks to pass. Check task health:

```bash
aws elbv2 describe-target-health --target-group-arn <target-group-arn>
```

#### Application Crashing

**Cause**: App fails to start or dependencies missing
- **Solution**: Check CloudWatch logs for error messages

```bash
aws logs tail /ecs/docker-nodejs --follow
```

## 💰 Cost Optimization

### Reduce Costs During Development

```hcl
# Stop all tasks without deleting infrastructure
desired_count = 0

# Use smaller memory allocation (if app supports)
task_memory = "256"

# Reduce log retention
log_retention_days = 1
```

### Estimated Monthly Costs (us-east-1)

| Component | 1 Task | 3 Tasks |
|-----------|--------|---------|
| Fargate (vCPU) | ~$2.50 | ~$7.50 |
| Fargate (Memory) | ~$0.26 | ~$0.79 |
| ALB | ~$16.20 | ~$16.20 |
| Data Transfer | ~$0.00 | ~$0.00 |
| **Total** | **~$19/mo** | **~$24/mo** |

*Prices vary by region and data transfer usage*

## 🧹 Cleanup

### Destroy All Infrastructure

```bash
terraform destroy
```

When prompted, type `yes` to confirm.

This will delete:
- ECS cluster and service
- Fargate tasks
- Application Load Balancer
- VPC and subnets
- Security groups
- IAM roles
- CloudWatch logs

**Warning**: This action is permanent and cannot be undone.

### Partial Cleanup

To keep infrastructure but stop tasks:

```bash
terraform apply -var='desired_count=0'
```

## 🔒 Security Best Practices

1. **Use private subnets for future databases**: The infrastructure includes private subnets for databases
2. **Enable HTTPS**: Add SSL certificate to ALB listener
3. **Restrict security groups**: Limit inbound rules to necessary IPs
4. **Use AWS Secrets Manager**: Store sensitive environment variables
5. **Enable CloudTrail**: Audit API calls
6. **Regular backups**: Implement backup strategy for data

## 📚 Additional Resources

- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [ECS Fargate Documentation](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/what-is-fargate.html)
- [AWS ALB Documentation](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [Node.js in Production](https://nodejs.org/en/docs/guides/nodejs-docker-webapp/)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📝 License

This project is licensed under the MIT License - see LICENSE file for details.

## ❓ FAQ

**Q: Can I use a different container port?**
A: Yes, update `container_port` in `variables.tf` and rebuild your Docker image accordingly.

**Q: How do I add a database?**
A: Create RDS instance in private subnets and update security groups to allow ECS tasks to connect.

**Q: Can I use HTTPS?**
A: Yes, add an ACM certificate to the ALB listener and update the protocol to HTTPS.

**Q: How do I scale to multiple tasks?**
A: Set `desired_count = 3` (or higher) in `terraform.tfvars` and run `terraform apply`.

**Q: What regions are supported?**
A: All AWS regions that support ECS Fargate. Set `aws_region` in `terraform.tfvars`.

---

**Created**: November 2025  
**Last Updated**: November 27, 2025  
**Terraform Version**: >= 1.0  
**AWS Provider Version**: ~> 5.0
