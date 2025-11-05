# AWS ECS Fargate Demo - One-Click Deploy

This repository demonstrates a complete AWS ECS (Fargate) deployment with two containerized services behind an Application Load Balancer, deployed using Terraform and GitHub Actions.

## Architecture

- **Two Services**: Java 17 Spring Boot API (`/health` endpoint) and Nginx static web server
- **Infrastructure**: VPC with 2 AZs (public + private subnets), ECS Fargate cluster, ALB with path-based routing
- **CI/CD**: GitHub Actions pipeline with OIDC authentication, ECR image builds, and Terraform deployment
- **Region**: ap-southeast-2 (Sydney)

## Project Structure

```
├── apps/
│   ├── api/                 # Java Spring Boot API service
│   │   ├── src/main/java/   # Java source code
│   │   ├── pom.xml         # Maven dependencies
│   │   └── Dockerfile      # Multi-stage API container build
│   └── web/                # Nginx web service
│       ├── index.html      # Static web page
│       ├── nginx.conf      # Nginx configuration
│       └── Dockerfile      # Web container image
├── infra/                  # Terraform infrastructure
│   ├── main.tf            # Provider and data sources
│   ├── variables.tf       # Input variables
│   ├── outputs.tf         # Output values
│   ├── vpc.tf             # VPC, subnets (no NAT gateways for cost savings)
│   ├── security_groups.tf # Security groups
│   ├── ecs.tf             # ECS cluster, services, tasks
│   └── load_balancer.tf   # ALB, target groups, listeners
└── .github/
    └── workflows/
        └── deploy.yml     # CI/CD pipeline
```

## How to Deploy

### Prerequisites

1. **AWS Account** with appropriate permissions
2. **GitHub Repository** with this code
3. **AWS OIDC Provider** configured in your AWS account
4. **Java 17** (for local development only - Docker handles runtime)

### Step 1: Configure AWS OIDC Provider

Set up an OIDC provider in your AWS account to allow GitHub Actions to assume an AWS role:

1. Go to AWS IAM → Identity providers → Add provider
2. Select "OpenID Connect"
3. Provider URL: `https://token.actions.githubusercontent.com`
4. Audience: `sts.amazonaws.com`

### Step 2: Create IAM Role for GitHub Actions

Create an IAM role with the following trust policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::YOUR_ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:YOUR_GITHUB_USERNAME/YOUR_REPO_NAME:ref:refs/heads/main"
        }
      }
    }
  ]
}
```

Attach the following AWS managed policies to the role:
- `AmazonECS_FullAccess`
- `AmazonEC2FullAccess`
- `AmazonElasticContainerRegistryPublicFullAccess`
- `IAMFullAccess`
- `AmazonRoute53FullAccess`
- `CloudWatchLogsFullAccess`

### Step 3: Configure GitHub Secrets

Add the following secret to your GitHub repository:

- `AWS_ROLE_ARN`: The ARN of the IAM role created in Step 2

Go to: Repository Settings → Secrets and variables → Actions → New repository secret

### Step 4: Deploy

#### Option A: Automatic Deployment
Push code to the `main` branch, and the GitHub Actions workflow will automatically:
1. Build and push Docker images to ECR
2. Deploy infrastructure with Terraform
3. Update ECS services with new images

#### Option B: Manual Deployment
1. Go to your repository on GitHub
2. Click "Actions" tab
3. Select "Deploy to AWS ECS" workflow
4. Click "Run workflow" → "Run workflow"

### Step 5: Access Your Application

After deployment completes (typically 5-10 minutes), find your application URL:

1. **In GitHub Actions logs**: Look for the final step output showing the ALB DNS name
2. **In AWS Console**: 
   - Go to EC2 → Load Balancers
   - Find your load balancer named `ecs-fargate-demo`
   - Copy the DNS name
3. **Using Terraform output**:
   ```bash
   cd infra
   terraform output alb_dns_name
   ```

### Accessing Services

- **Web Service**: `http://YOUR_ALB_DNS_NAME/`
- **API Health Check**: `http://YOUR_ALB_DNS_NAME/health`

## Routing Configuration

The Application Load Balancer uses path-based routing:
- `/*` (default) → Web service (Nginx)
- `/health*` → API service (Flask)

## Local Development

### Test API Service
```bash
cd apps/api
# Using Maven (requires Java 17)
mvn spring-boot:run
# Visit http://localhost:8080/health

# Or using Docker
docker build -t api-service .
docker run -p 8080:80 api-service
# Visit http://localhost:8080/health
```

### Test Web Service
```bash
cd apps/web
docker build -t web-service .
docker run -p 8080:80 web-service
# Visit http://localhost:8080
```

## Infrastructure Details

### VPC Configuration
- **CIDR**: 10.0.0.0/16
- **Public Subnets**: 10.0.1.0/24, 10.0.2.0/24
- **Private Subnets**: 10.0.10.0/24, 10.0.11.0/24 (for future expansion)
- **ECS Tasks**: Deployed in public subnets (no NAT gateways for cost savings)

### ECS Configuration
- **Launch Type**: Fargate
- **CPU**: 256 (0.25 vCPU) per service
- **Memory**: 512 MB per service (optimized for Java with minimal JVM settings)
- **Desired Count**: 1 task per service

### Security
- ALB Security Group: Allows HTTP (80) and HTTPS (443) from anywhere
- ECS Tasks Security Group: Allows HTTP (80) only from ALB
- Private subnets: ECS tasks have no direct internet access

## Cleanup

To destroy all resources:

```bash
cd infra
terraform destroy
```

Or delete the CloudFormation stack if you used AWS console deployment.

## Troubleshooting

### Common Issues

1. **OIDC Permission Errors**: Verify the trust policy in your IAM role includes the correct repository path
2. **ECR Access Denied**: Ensure your IAM role has ECR permissions
3. **ECS Service Won't Start**: Check CloudWatch logs for container errors
4. **ALB Health Checks Failing**: Verify security group rules and service health endpoints

### Monitoring

- **ECS Services**: AWS Console → ECS → Clusters → ecs-fargate-demo
- **Application Logs**: CloudWatch → Log Groups → `/ecs/ecs-fargate-demo-api` or `/ecs/ecs-fargate-demo-web`
- **ALB Health**: EC2 → Target Groups → Check health status

### Costs

This setup uses:
- 1 Application Load Balancer (~$22/month)
- 2 Fargate tasks (~$15/month for minimal configuration)
- ECR storage (~$1/month for small images)

Estimated monthly cost: ~$38 USD for continuous operation.
**Cost Savings**: Removed NAT Gateways saves ~$64/month compared to typical setups.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test locally
5. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.