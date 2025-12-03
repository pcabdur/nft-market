# NFT Marketplace Deployment Makefile
# Provides convenient commands for deployment management

.PHONY: help setup build deploy deploy-lightsail deploy-ecs clean destroy logs status

# Default target
help:
	@echo "NFT Marketplace Deployment Commands"
	@echo "=================================="
	@echo ""
	@echo "Setup Commands:"
	@echo "  setup           - Setup production environment"
	@echo "  build           - Build and push Docker images to ECR"
	@echo ""
	@echo "Deployment Commands:"
	@echo "  deploy          - Complete deployment (Lightsail by default)"
	@echo "  deploy-lightsail - Deploy to AWS Lightsail"
	@echo "  deploy-ecs      - Deploy to AWS ECS Fargate"
	@echo ""
	@echo "Management Commands:"
	@echo "  status          - Check deployment status"
	@echo "  logs            - View application logs"
	@echo "  clean           - Clean up local Docker images"
	@echo "  destroy         - Destroy AWS infrastructure"
	@echo ""
	@echo "Environment Variables:"
	@echo "  DOMAIN_NAME     - Your domain name (required)"
	@echo "  DEPLOYMENT_TYPE - lightsail or ecs (default: lightsail)"
	@echo "  AWS_REGION      - AWS region (default: us-east-1)"
	@echo ""
	@echo "Examples:"
	@echo "  make setup DOMAIN_NAME=myapp.com"
	@echo "  make deploy DOMAIN_NAME=myapp.com"
	@echo "  make deploy-ecs DOMAIN_NAME=myapp.com"

# Setup production environment
setup:
	@echo "Setting up production environment..."
	@./scripts/setup-env.sh

# Build and push Docker images
build:
	@echo "Building and pushing Docker images..."
	@./scripts/build-and-push.sh

# Complete deployment (Lightsail by default)
deploy:
	@echo "Starting complete deployment..."
	@./scripts/deploy.sh --domain $(DOMAIN_NAME) --deployment-type $(or $(DEPLOYMENT_TYPE),lightsail)

# Deploy to Lightsail
deploy-lightsail:
	@echo "Deploying to AWS Lightsail..."
	@./scripts/deploy.sh --domain $(DOMAIN_NAME) --deployment-type lightsail

# Deploy to ECS Fargate
deploy-ecs:
	@echo "Deploying to AWS ECS Fargate..."
	@./scripts/deploy.sh --domain $(DOMAIN_NAME) --deployment-type ecs

# Check deployment status
status:
	@echo "Checking deployment status..."
	@if [ "$(DEPLOYMENT_TYPE)" = "ecs" ] || [ -z "$(DEPLOYMENT_TYPE)" ]; then \
		echo "ECS Service Status:"; \
		aws ecs describe-services --cluster nft-marketplace-cluster --services nft-marketplace-service --query 'services[0].{Status:status,RunningCount:runningCount,DesiredCount:desiredCount}' --output table 2>/dev/null || echo "ECS service not found"; \
		echo ""; \
		echo "ALB Status:"; \
		aws elbv2 describe-load-balancers --names nft-marketplace-alb --query 'LoadBalancers[0].{State:State.Code,DNSName:DNSName}' --output table 2>/dev/null || echo "ALB not found"; \
	else \
		echo "Lightsail Instance Status:"; \
		aws lightsail get-instance --instance-name nft-marketplace-instance --query 'instance.{State:state.name,PublicIP:publicIpAddress,BlueprintId:blueprintId}' --output table 2>/dev/null || echo "Lightsail instance not found"; \
	fi

# View application logs
logs:
	@echo "Viewing application logs..."
	@if [ "$(DEPLOYMENT_TYPE)" = "ecs" ] || [ -z "$(DEPLOYMENT_TYPE)" ]; then \
		echo "ECS Logs:"; \
		aws logs tail /ecs/nft-marketplace-frontend --follow --since 1h || echo "No frontend logs found"; \
		aws logs tail /ecs/nft-marketplace-backend --follow --since 1h || echo "No backend logs found"; \
	else \
		echo "Lightsail logs - connect to instance and run: docker-compose logs -f"; \
		LIGHTSAIL_IP=$$(aws lightsail get-instance --instance-name nft-marketplace-instance --query 'instance.publicIpAddress' --output text 2>/dev/null); \
		if [ "$$LIGHTSAIL_IP" != "None" ] && [ "$$LIGHTSAIL_IP" != "" ]; then \
			echo "Instance IP: $$LIGHTSAIL_IP"; \
			echo "Connect with: ssh -i ~/.ssh/lightsail-key.pem ubuntu@$$LIGHTSAIL_IP"; \
		else \
			echo "Could not retrieve Lightsail instance IP"; \
		fi; \
	fi

# Clean up local Docker images
clean:
	@echo "Cleaning up local Docker images..."
	@docker rmi $$(docker images "nft-marketplace*" -q) 2>/dev/null || true
	@docker rmi $$(docker images "*nft-marketplace*" -q) 2>/dev/null || true
	@docker system prune -f

# Destroy AWS infrastructure
destroy:
	@echo "Destroying AWS infrastructure..."
	@read -p "Are you sure you want to destroy all AWS resources? (y/N): " confirm && [ "$$confirm" = "y" ] || exit 1
	@cd terraform && terraform destroy -var="domain_name=$(DOMAIN_NAME)" -var="deployment_type=$(or $(DEPLOYMENT_TYPE),lightsail)"

# Quick deployment for development
dev-deploy:
	@echo "Quick deployment for development..."
	@docker-compose up --build -d
	@echo "Development environment running at:"
	@echo "Frontend: http://localhost:3000"
	@echo "Backend: http://localhost:8080"

# Stop development environment
dev-stop:
	@echo "Stopping development environment..."
	@docker-compose down

# Update deployment (skip infrastructure setup)
update:
	@echo "Updating application deployment..."
	@./scripts/build-and-push.sh
	@./scripts/deploy.sh --skip-terraform --domain $(DOMAIN_NAME) --deployment-type $(or $(DEPLOYMENT_TYPE),lightsail)

# Test endpoints
test:
	@echo "Testing application endpoints..."
	@if [ -z "$(DOMAIN_NAME)" ]; then \
		echo "Error: DOMAIN_NAME is required"; \
		exit 1; \
	fi
	@echo "Testing frontend..."
	@curl -s -o /dev/null -w "Frontend: %{http_code}\n" https://$(DOMAIN_NAME) || echo "Frontend: Failed"
	@echo "Testing API..."
	@curl -s -o /dev/null -w "API: %{http_code}\n" https://$(DOMAIN_NAME)/api/health || echo "API: Failed"

# Show deployment costs
costs:
	@echo "Estimated Monthly Costs:"
	@echo "========================"
	@echo "Lightsail Option:"
	@echo "  - Lightsail Instance (2 vCPU, 4GB): ~\$20/month"
	@echo "  - Route 53 Hosted Zone: \$0.50/month"
	@echo "  - ACM Certificate: Free"
	@echo "  - ECR Storage: ~\$1-5/month"
	@echo "  - Total: ~\$22-26/month"
	@echo ""
	@echo "ECS Fargate Option:"
	@echo "  - ECS Fargate (1 vCPU, 2GB): ~\$30/month"
	@echo "  - Application Load Balancer: ~\$16/month"
	@echo "  - Route 53 Hosted Zone: \$0.50/month"
	@echo "  - ACM Certificate: Free"
	@echo "  - ECR Storage: ~\$1-5/month"
	@echo "  - Total: ~\$48-52/month"

# Validate configuration
validate:
	@echo "Validating configuration..."
	@if [ -z "$(DOMAIN_NAME)" ]; then \
		echo "❌ DOMAIN_NAME is required"; \
		exit 1; \
	else \
		echo "✅ DOMAIN_NAME is set: $(DOMAIN_NAME)"; \
	fi
	@if [ ! -f .env.production ]; then \
		echo "❌ .env.production file not found. Run 'make setup' first."; \
		exit 1; \
	else \
		echo "✅ .env.production file exists"; \
	fi
	@if ! command -v aws >/dev/null 2>&1; then \
		echo "❌ AWS CLI not found"; \
		exit 1; \
	else \
		echo "✅ AWS CLI is installed"; \
	fi
	@if ! command -v terraform >/dev/null 2>&1; then \
		echo "❌ Terraform not found"; \
		exit 1; \
	else \
		echo "✅ Terraform is installed"; \
	fi
	@if ! command -v docker >/dev/null 2>&1; then \
		echo "❌ Docker not found"; \
		exit 1; \
	else \
		echo "✅ Docker is installed"; \
	fi
	@echo "✅ Configuration validation passed"