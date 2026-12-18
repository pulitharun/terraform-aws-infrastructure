# Automated AWS Infrastructure Provisioning, Monitoring and Security Hardening

![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900)
![Terraform](https://img.shields.io/badge/Terraform-Infrastructure%20as%20Code-844FBA)
![Linux](https://img.shields.io/badge/Linux-Amazon%20Linux%202023-FCC624)
![Checkov](https://img.shields.io/badge/Checkov-48%20Passed-brightgreen)
![GitHub Actions](https://github.com/pulitharun/terraform-aws-infrastructure/actions/workflows/terraform-ci.yml/badge.svg)

## Project Overview

A hands-on AWS Cloud and DevOps project demonstrating automated infrastructure provisioning, modular Infrastructure as Code (IaC), network security, identity and access management, infrastructure monitoring, logging and automated security validation.

The project provisions and manages 21 AWS resources using Terraform, with GitHub Actions providing continuous integration and infrastructure security checks.

The infrastructure is designed as a cost-conscious learning environment that demonstrates practical cloud engineering and DevSecOps principles.

## Project Objectives

- Automate AWS infrastructure provisioning using Terraform.
- Build reusable and maintainable infrastructure modules.
- Implement secure network access controls.
- Configure IAM roles and scoped permissions.
- Automate Linux web server configuration.
- Implement infrastructure monitoring and alerting.
- Capture rejected network traffic using VPC Flow Logs.
- Integrate automated infrastructure validation and security scanning.
- Minimise unnecessary AWS expenditure.

## Architecture

![AWS Infrastructure Architecture](docs/architecture-aws.svg)

GitHub Actions validates the Terraform configuration without automatically deploying AWS resources. Infrastructure deployment is performed separately through the authenticated Terraform CLI.

## Technology Stack

| Technology | Purpose |
|---|---|
| AWS | Cloud infrastructure platform |
| Terraform | Infrastructure as Code |
| Amazon Linux 2023 | EC2 operating system |
| Nginx | Web server |
| Bash | EC2 bootstrap automation |
| AWS CLI | Cloud administration and verification |
| AWS IAM Identity Center | SSO-based authentication |
| Git | Version control |
| GitHub | Source code management |
| GitHub Actions | Continuous integration |
| Checkov | Infrastructure security scanning |
| VS Code | Development environment |

## AWS Services and Components

| Service | Implementation |
|---|---|
| Amazon VPC | Isolated virtual network |
| Public Subnet | EC2 network placement |
| Internet Gateway | Internet connectivity |
| Route Table | Network traffic routing |
| Security Groups | Restricted inbound access |
| Amazon EC2 | Linux compute instance |
| AWS IAM | Service roles and permissions |
| CloudWatch | CPU monitoring and alarms |
| CloudWatch Logs | VPC Flow Logs storage |
| VPC Flow Logs | Rejected network traffic logging |
| Amazon SNS | Email alert notifications |
| IAM Identity Center | AWS CLI authentication |

## Terraform Modules

The infrastructure is organised into three reusable modules.

### Networking Module

- VPC with CIDR block `10.0.0.0/16`.
- Public subnet with CIDR block `10.0.1.0/24`.
- Internet gateway and public route table.
- Security group with restricted SSH and HTTP access.
- Default security group with no inbound or outbound rules.
- VPC Flow Logs for rejected traffic.
- CloudWatch log group.
- IAM role and scoped permissions for log delivery.

### Compute Module

- Amazon EC2 t3.micro instance.
- Amazon Linux 2023 operating system.
- SSH key pair.
- 8 GiB gp3 root storage.
- Automated Nginx installation using user data.
- EC2 IAM role and instance profile.
- IMDSv2 enforcement.
- Terraform lifecycle protection.

### Monitoring Module

- CloudWatch CPU utilisation alarm.
- SNS notification topic.
- Email subscription.
- CPU utilisation threshold of 70%.
- Two consecutive five-minute evaluation periods.
- Missing metric data treated as non-breaching.


## Project Structure

```text
terraform-aws-infrastructure/
|-- .github/
|   `-- workflows/
|       `-- terraform-ci.yml
|-- docs/
|   |-- architecture.svg
|   `-- architecture-aws.svg
|-- modules/
|   |-- networking/
|   |   |-- main.tf
|   |   |-- variables.tf
|   |   `-- outputs.tf
|   |-- compute/
|   |   |-- main.tf
|   |   |-- variables.tf
|   |   |-- outputs.tf
|   |   `-- scripts/
|   |       `-- install_nginx.sh
|   `-- monitoring/
|       |-- main.tf
|       |-- variables.tf
|       `-- outputs.tf
|-- .gitignore
|-- .terraform.lock.hcl
|-- README.md
|-- main.tf
|-- providers.tf
|-- variables.tf
`-- outputs.tf
```


## Security Implementation

### Identity and Access Management

- AWS authentication through IAM Identity Center and SSO.
- No hardcoded AWS access keys in Terraform configuration.
- Dedicated IAM roles for EC2 and VPC Flow Logs.
- EC2 instance profile attached to the compute instance.
- CloudWatch Logs permissions scoped to the designated log group where supported.
- DescribeLogGroups uses wildcard resource scope because the action does not support resource-level restriction.

### Network Security

- SSH access restricted to a trusted source IP address.
- HTTP access restricted to a trusted source IP address.
- Automatic public IP assignment disabled at subnet level.
- Public IP explicitly configured for the lab EC2 instance.
- Default VPC security group rules removed.
- Rejected network traffic captured through VPC Flow Logs.

The lab permits outbound IPv4 traffic. More restrictive egress controls would be appropriate for a production deployment.

### EC2 Security

- Instance Metadata Service Version 2 (IMDSv2) enforced.
- SSH key-based authentication.
- Terraform prevent_destroy lifecycle protection.
- Private SSH keys excluded from version control.
- Terraform state and sensitive local configuration excluded from version control.

## Monitoring and Logging

### CloudWatch Monitoring

| Configuration | Value |
|---|---|
| Metric | CPUUtilization |
| Namespace | AWS/EC2 |
| Statistic | Average |
| Threshold | Greater than 70% |
| Evaluation periods | 2 |
| Period | 300 seconds |
| Notification | Amazon SNS |
| Missing data | Not breaching |

### VPC Flow Logs

| Configuration | Value |
|---|---|
| Traffic type | REJECT |
| Destination | CloudWatch Logs |
| Aggregation interval | 600 seconds |
| Log retention | 1 day |
| Flow Log status | ACTIVE |
| Reported delivery status | SUCCESS |

Rejected traffic logging supports network troubleshooting and security visibility.

Log delivery was verified by generating a connection attempt to TCP port 8080 and inspecting the corresponding REJECT records in CloudWatch Logs.

## Runtime Validation and Testing

| Test | Observed result |
|---|---|
| Terraform plan | No infrastructure changes required during baseline validation |
| EC2 startup and shutdown | Instance lifecycle verified |
| SSH connectivity | Successful from the trusted network |
| Nginx HTTP access | HTTP 200 response locally and externally from the trusted network |
| IMDSv2 | Tokenless request rejected with HTTP 401; authenticated metadata request succeeded |
| CloudWatch metrics | Actual EC2 CPU utilisation datapoints retrieved |
| SNS notifications | Email subscription and direct test notification verified |
| CloudWatch alarm notification | Email received following a controlled ALARM state test |
| Alarm recovery | Automatic return to OK based on CPU metrics verified |
| Restricted TCP port | Connection to port 8080 failed; matching REJECT flow records observed |

The alarm notification test used a controlled state transition rather than a sustained CPU threshold breach. The temporary `cloudwatch:SetAlarmState` permission was removed after validation. The connection attempt to an unpermitted port (TCP 8080) and matching `REJECT` records in CloudWatch Logs verified rejected traffic logging and network access enforcement for that port.

## Continuous Integration and DevSecOps

GitHub Actions automatically validates infrastructure code on pushes and pull requests targeting the main branch. Manual workflow execution is also supported.

The pipeline performs:

1. Repository checkout.
2. Terraform installation.
3. Recursive Terraform formatting checks.
4. Terraform initialisation without backend configuration.
5. Terraform configuration validation.
6. Checkov infrastructure security scanning.

```mermaid
flowchart LR
    A[Git Push or Pull Request] --> B[GitHub Actions]
    B --> C[Terraform Format Check]
    C --> D[Terraform Init]
    D --> E[Terraform Validate]
    E --> F[Checkov Scan]
    F --> G{Checks Passed?}
    G -->|Yes| H[Successful Pipeline]
    G -->|No| I[Failed Pipeline]
```

Security scanning is enforced with `soft_fail: false`.

The pipeline uses read-only repository permissions and does not automatically apply infrastructure changes or require AWS deployment credentials.

## Security Scan Results

Latest local Checkov scan:

| Result | Count |
|---|---:|
| Passed | 48 |
| Failed | 0 |
| Skipped | 7 |
| Total | 55 |

All non-skipped checks passed.

The latest GitHub Actions workflow also completed successfully without reported warnings or errors.

### Documented Security Exceptions

| Check ID | Reason |
|---|---|
| CKV_AWS_135 | t3.micro provides EBS optimisation by default; explicit configuration would require instance replacement. |
| CKV_AWS_126 | Basic EC2 monitoring is used to reduce lab costs. |
| CKV2_AWS_5 | Security group association is managed across Terraform modules and verified in AWS. |
| CKV_AWS_88 | A public IP is required for direct lab access, with restricted inbound rules. |
| CKV_AWS_26 | SNS customer-managed KMS encryption is deferred due to cost and CloudWatch publishing requirements. |
| CKV_AWS_158 | Default CloudWatch Logs encryption is used instead of a customer-managed KMS key. |
| CKV_AWS_338 | One-day log retention is configured to minimise lab storage costs. |

These exceptions are documented learning-environment decisions and do not represent full production security compliance.

## Deployment Instructions

### Prerequisites

- AWS account with appropriate IAM permissions.
- Terraform CLI.
- AWS CLI v2.
- Configured AWS SSO profile.
- Git.
- SSH key pair.
- Python and Checkov for local security scanning.

Terraform version used: `1.16.6`.

AWS region: `us-east-1`.

### 1. Clone the Repository

```powershell
git clone https://github.com/pulitharun/terraform-aws-infrastructure.git
cd terraform-aws-infrastructure
```

### 2. Authenticate with AWS

Configure an AWS SSO profile if required:

```powershell
aws configure sso
```

Authenticate using the configured profile:

```powershell
aws sso login --profile terraform-sso
```

Verify authentication:

```powershell
aws sts get-caller-identity --profile terraform-sso
```

### 3. Configure Deployment Variables

Provide the SSH public key:

```powershell
$env:TF_VAR_ssh_public_key = (Get-Content "$env:USERPROFILE\.ssh\terraform-lab-ec2.pub" -Raw).Trim()
```

Create or update the local Terraform variable configuration with the notification email address.

Review the configured AWS profile, region, AMI and trusted source IP before deployment.

Do not commit private keys, credentials, sensitive variable files or Terraform state.

### 4. Initialise Terraform

```powershell
terraform init
```

### 5. Format and Validate

```powershell
terraform fmt -recursive
terraform validate
```

### 6. Review Infrastructure Changes

```powershell
terraform plan
```

Review all planned resource additions, modifications and deletions before proceeding.

### 7. Deploy Infrastructure

```powershell
terraform apply
```

Confirm the SNS email subscription when the confirmation email is received.

### 8. Verify Managed Infrastructure

```powershell
terraform state list
terraform output
```

### 9. Run Local Security Scanning

Install Checkov:

```powershell
py -m pip install checkov
```

Run the scan:

```powershell
py -m checkov.main -d . --framework terraform --compact --quiet
```

### 10. Tear Down Infrastructure (Optional)

Only perform this step when you intend to delete the lab environment. Destruction can permanently remove the EC2 root volume, logs and other managed resources. Back up required data and verify the AWS account, region and Terraform state before proceeding.

Temporarily disable `prevent_destroy` for the EC2 instance in `modules/compute/main.tf`, then review the destruction plan:

```powershell
terraform plan -destroy
```

If every planned deletion is intended, run:

```powershell
terraform destroy
```

Restore the lifecycle protection in the configuration before a future deployment. A full destroy-and-rebuild cycle has not yet been validated.

## Cost Optimisation

The project incorporates several cost-conscious infrastructure decisions:

- t3.micro EC2 instance.
- Basic CloudWatch monitoring.
- 8 GiB gp3 root storage.
- One-day VPC Flow Logs retention.
- Rejected traffic logging instead of all traffic logging.
- Standard CPU credit configuration.
- EC2 stopped when not required.
- Customer-managed KMS keys deferred.

Stopping EC2 reduces compute charges but does not eliminate all AWS costs. Storage, monitoring, logging and other applicable services may continue to incur charges.

Billing inspection confirmed a gp3 storage rate of $0.08 per GB-month in the deployment region, equivalent to approximately $0.64 per month for the 8 GiB root volume, excluding tax and other applicable charges. This is an observed rate, not a guarantee of future pricing. AWS billing should be reviewed regularly.

## Troubleshooting and Lessons Learned

| Challenge | Resolution |
|---|---|
| Terraform AWS permission errors | Identified missing API permissions and updated the IAM permission set. |
| Expired SSO authentication | Re-authenticated using AWS CLI SSO login. |
| Partially created IAM resources | Inspected Terraform state and resolved tainted resources after verification. |
| Security group access configuration | Restricted SSH and HTTP access to a trusted source IP. |
| VPC Flow Logs IAM permissions | Separated permissions according to supported resource scopes. |
| SNS encryption constraints | Evaluated KMS key permissions and documented the lab-specific exception. |
| Checkov command execution on Windows | Used the Python module entry point to execute Checkov. |
| GitHub Actions runtime warnings | Updated workflow action versions. |
| Security pipeline enforcement | Disabled Checkov soft-fail behaviour. |
| Accidental infrastructure replacement risk | Reviewed Terraform plans and implemented EC2 lifecycle protection. |

## Future Improvements

- Encrypt the existing EBS root volume through a controlled replacement or migration; the current root volume is unencrypted and regional encryption by default is disabled.
- Perform negative SSH and HTTP access testing from an untrusted external network.
- Validate alarm triggering through a sustained CPU threshold breach and complete a clean destroy-and-rebuild test.
- Implement encrypted remote Terraform state with native S3 state locking.
- Introduce private subnets and private instance management.
- Implement AWS Systems Manager Session Manager.
- Introduce more restrictive outbound network controls.
- Implement customer-managed KMS encryption where appropriate.
- Extend monitoring with application-level metrics.
- Configure longer log retention for production requirements.
- Integrate TFLint for additional Terraform linting.
- Introduce GitHub OIDC authentication and automated Terraform plans for pull requests.
- Evaluate automated deployment with approval gates separately.
- Extend infrastructure availability across multiple Availability Zones.

## Skills Demonstrated

- AWS cloud infrastructure administration
- Infrastructure as Code
- Terraform modular architecture
- Linux system administration
- AWS networking
- Identity and access management
- Infrastructure monitoring and logging
- DevSecOps and continuous integration
- Infrastructure security scanning
- Cloud troubleshooting
- Cost optimisation
- Git-based infrastructure management

## Author

**Sai Tharun Puli**

MSc Computing (with Industrial Placement) - Distinction

Cloud Engineering | DevOps | Infrastructure Automation

[LinkedIn](https://www.linkedin.com/in/pulisaitharun/)
