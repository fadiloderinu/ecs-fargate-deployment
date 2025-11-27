# Terraform ECS Fargate Deployment

This Terraform configuration deploys a complete, production-ready infrastructure for running a Node.js application on AWS ECS Fargate with an Application Load Balancer.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                        VPC (10.0.0.0/16)                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │        Public Subnet (10.0.1.0/24)                   │   │
│  │  ┌────────────────────────────────────────────────┐  │   │
│  │  │  Application Load Balancer (Port 80)          │  │   │
│  │  │  - Routes traffic to ECS tasks                │  │   │
│  │  └────────────────────────────────────────────────┘  │   │
│  │  ┌────────────────────────────────────────────────┐  │   │
│  │  │  NAT Gateway                                  │  │   │
│  │  │  - Provides outbound internet access for      │  │   │
│  │  │    private subnet resources                   │  │   │
│  │  └────────────────────────────────────────────────┘  │   │
│  └──────────────────────────────────────────────────────┘   │
│                          ↓ (routes traffic)                  │
│  ┌──────────────────────────────────────────────────────┐   │
│  │      Private Subnet (10.0.2.0/24)                   │   │
│  │  ┌────────────────────────────────────────────────┐  │   │
│  │  │  ECS Fargate Tasks (256 CPU, 512 MB Memory)  │  │   │
│  │  │  - Docker container running Node.js app      │  │   │
│  │  │  - Auto-scales based on CPU/Memory metrics   │  │   │
│  │  └────────────────────────────────────────────────┘  │   │
│  │  ┌────────────────────────────────────────────────┐  │   │
│  │  │  CloudWatch Logs                              │  │   │
│  │  │  - Logs from ECS tasks                        │  │   │
│  │  └────────────────────────────────────────────────┘  │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

## Infrastructure Components

### Networking
- **VPC**: Main virtual network (10.0.0.0/16)
- **Public Subnet**: Houses the Application Load Balancer
- **Private Subnet**: Hosts ECS Fargate tasks
- **Internet Gateway**: Enables internet access to public subnet
- **NAT Gateway**: Provides outbound internet access from private subnet
- **Route Tables**: Manage traffic routing

### Load Balancing
- **Application Load Balancer (ALB)**: Distributes incoming traffic
- **Target Group**: Routes traffic to ECS tasks on port 3000
- **Health Checks**: Monitors task health (checks every 30 seconds)

### ECS Container Orchestration
- **ECS Cluster**: Container orchestration cluster
- **Task Definition**: Specifies Docker image, CPU (256), Memory (512 MB), environment variables
- **ECS Service**: Manages desired count and auto-scaling of tasks
- **Auto Scaling**: Scales tasks based on CPU (70%) and Memory (80%) utilization

### Security
- **ALB Security Group**: Allows inbound HTTP (80) and HTTPS (443)
- **ECS Tasks Security Group**: Allows inbound traffic from ALB only
- **IAM Roles**: 
  - Task Execution Role: Pulls Docker image and writes logs
  - Task Role: Application-specific permissions

### Monitoring
- **CloudWatch Log Group**: Centralized logging for all tasks
- **Container Insights**: Enables detailed ECS cluster monitoring

## Prerequisites

1. **AWS Account**: With appropriate permissions to create resources
2. **Terraform**: Version >= 1.0
3. **AWS CLI**: Configured with your credentials (optional, for manual verification)
4. **Docker Image**: 
   - Pushed to Amazon ECR (Elastic Container Registry), OR
   - Available on Docker Hub

## Getting Started

### Step 1: Create terraform.tfvars

Copy the example file and add your configuration:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and add your Docker image URI:

```hcl
container_image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/docker-nodejs:latest"
```

Or if using Docker Hub:

```hcl
container_image = "yourusername/docker-nodejs:latest"
```

### Step 2: Initialize Terraform

```bash
terraform init
```

### Step 3: Review the Plan

```bash
terraform plan
```

### Step 4: Apply the Configuration

```bash
terraform apply
```

When prompted, review the changes and type `yes` to proceed.

### Step 5: Retrieve Outputs

```bash
terraform output
```

The ALB DNS name will be displayed. Use it to access your application:

```
http://<load_balancer_dns>
```

## Variables

### Required Variables
- `container_image`: Docker image URI (no default)

### Optional Variables with Defaults
- `aws_region`: AWS region (default: "us-east-1")
- `app_name`: Application name (default: "docker-nodejs")
- `vpc_cidr`: VPC CIDR block (default: "10.0.0.0/16")
- `public_subnet_cidr`: Public subnet CIDR (default: "10.0.1.0/24")
- `private_subnet_cidr`: Private subnet CIDR (default: "10.0.2.0/24")
- `container_port`: Container port (default: 3000)
- `task_cpu`: CPU units - 256, 512, 1024, 2048, or 4096 (default: "256")
- `task_memory`: Memory in MB (default: "512")
- `desired_count`: Number of tasks (default: 1)
- `min_capacity`: Minimum tasks for auto-scaling (default: 1)
- `max_capacity`: Maximum tasks for auto-scaling (default: 4)
- `log_retention_days`: CloudWatch log retention (default: 7)
- `container_environment_variables`: Environment variables for the container (default: NODE_ENV=production)

## File Structure

```
├── main.tf                      # Main infrastructure resources
├── variables.tf                 # Variable definitions
├── outputs.tf                   # Output values
├── terraform.tfvars.example     # Example variables file
└── README.md                    # This file
```

## Outputs

After applying the configuration, the following outputs are available:

- `load_balancer_dns`: DNS name to access your application
- `load_balancer_arn`: ARN of the load balancer
- `ecs_cluster_name`: Name of the ECS cluster
- `ecs_service_name`: Name of the ECS service
- `cloudwatch_log_group_name`: CloudWatch log group name
- `vpc_id`: VPC ID
- `private_subnet_id`: Private subnet ID
- `public_subnet_id`: Public subnet ID
- `ecs_task_definition_arn`: Task definition ARN
- `target_group_arn`: Target group ARN

## Accessing Application Logs

View logs in CloudWatch:

```bash
aws logs tail /ecs/docker-nodejs --follow
```

Or through the AWS Console:
1. Navigate to CloudWatch → Logs
2. Select the log group `/ecs/docker-nodejs`
3. View log streams from your tasks

## Auto-Scaling Behavior

The ECS Service includes automatic scaling policies:

- **CPU Scaling**: Scales up when CPU utilization exceeds 70%
- **Memory Scaling**: Scales up when memory utilization exceeds 80%
- **Min Tasks**: Minimum of 1 task always running
- **Max Tasks**: Maximum of 4 tasks (configurable)

## Cost Optimization

To reduce costs during development:

1. Modify `desired_count = 0` to stop tasks without deleting infrastructure
2. Use `task_memory = "512"` and `task_cpu = "256"` for small applications
3. Set `log_retention_days = 1` for shorter log retention
4. Scale down `max_capacity` to reduce auto-scaling limits

## Destroying Infrastructure

To remove all resources:

```bash
terraform destroy
```

When prompted, type `yes` to confirm deletion of all resources.

## Troubleshooting

### Tasks failing to start

1. Check the task definition image URI is correct
2. Verify the image is accessible (check ECR or Docker Hub permissions)
3. Review task logs: `aws logs tail /ecs/docker-nodejs --follow`

### ALB showing unhealthy targets

1. Verify the application is listening on port 3000
2. Check security group rules allow traffic from ALB
3. Review container logs for application errors

### Cannot reach the application

1. Verify ALB DNS name is correct from `terraform output`
2. Wait 2-3 minutes for tasks to initialize
3. Check ALB target group health status in AWS Console

## Best Practices Implemented

✅ Private subnet for ECS tasks (security)
✅ NAT Gateway for outbound traffic (security)
✅ Application Load Balancer with health checks
✅ Auto-scaling based on metrics
✅ CloudWatch logging and monitoring
✅ Container Insights enabled
✅ Separate IAM roles for task execution and application
✅ Security groups with least privilege access
✅ 256 CPU / 512 MB memory (recommended for small apps)

## Production Considerations

For production deployments, consider:

1. **HTTPS**: Add SSL/TLS certificate to ALB listener
2. **Multi-AZ**: Deploy to multiple availability zones
3. **Database**: Add RDS or DynamoDB for data persistence
4. **Secrets**: Use AWS Secrets Manager for sensitive data
5. **Backup**: Implement backup and disaster recovery
6. **Monitoring**: Enable CloudWatch alarms for critical metrics
7. **Rate Limiting**: Add WAF (Web Application Firewall) rules
8. **Domain**: Attach a custom domain via Route 53

## Support

For issues or questions:
1. Check AWS Terraform Provider documentation
2. Review CloudWatch logs for detailed error messages
3. Consult AWS documentation on ECS Fargate

---

**Last Updated**: November 2025
**Terraform Version**: >= 1.0
**AWS Provider Version**: ~> 5.0
