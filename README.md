# 🚀 Enterprise 3-Tier Highly Available & Scalable Web Application on AWS

[![AWS](https://img.shields.io/badge/AWS-Cloud%20Architecture-232F3E?style=for-the-badge&logo=amazonwebservices&logoColor=white)](https://aws.amazon.com/)
[![Architecture](https://img.shields.io/badge/Architecture-3--Tier%20Web%20App-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)](https://aws.amazon.com/architecture/)
[![Region](https://img.shields.io/badge/AWS%20Region-ap--south--1%20(Mumbai)-0073BB?style=for-the-badge&logo=amazon-ec2&logoColor=white)](https://aws.amazon.com/about-aws/global-infrastructure/regions_az/)
[![High Availability](https://img.shields.io/badge/Availability-Multi--AZ%20(99.99%25)-success?style=for-the-badge&logo=shield&logoColor=white)](https://aws.amazon.com/)
[![Security](https://img.shields.io/badge/Security-SSL%2FTLS%20%7C%20Zero--Trust%20SGs-blueviolet?style=for-the-badge&logo=letsencrypt&logoColor=white)](https://aws.amazon.com/certificate-manager/)

---

## 📌 Table of Contents

- [Executive Summary](#-executive-summary)
- [System Architecture](#-system-architecture)
  - [High-Level Architecture Diagram](#high-level-architecture-diagram)
  - [Architecture Flow Diagram](#architecture-flow-diagram)
- [3-Tier Architecture Breakdown](#-3-tier-architecture-breakdown)
  - [Tier 1: Presentation & Ingress Tier](#tier-1-presentation--ingress-tier-web-layer)
  - [Tier 2: Application & Compute Tier](#tier-2-application--compute-tier-app-layer)
  - [Tier 3: Database & Persistence Tier](#tier-3-database--persistence-tier-data-layer)
- [AWS Services Utilized](#-aws-services-utilized)
- [Network & Security Architecture](#-network--security-architecture)
  - [VPC & Subnet Topology](#vpc--subnet-topology)
  - [Security Group Chaining Matrix](#security-group-chaining-matrix)
- [Observability, Logging & Alerting](#-observability-logging--alerting)
- [Screenshots & Verification Gallery](#-screenshots--verification-gallery)
- [Step-by-Step Deployment Guide](#-step-by-step-deployment-guide)
  - [1. VPC & Networking Foundation](#1-vpc--networking-foundation)
  - [2. Database Tier Setup (RDS MySQL)](#2-database-tier-setup-rds-mysql)
  - [3. Application Tier & Launch Template](#3-application-tier--launch-template)
  - [4. Auto Scaling & Load Balancing](#4-auto-scaling--load-balancing)
  - [5. Route 53 DNS & ACM SSL/TLS](#5-route-53-dns--acm-ssltls)
  - [6. CloudWatch & SNS Notification Setup](#6-cloudwatch--sns-notification-setup)
- [Challenges & Engineering Solutions](#-challenges--engineering-solutions)
- [Key Learning Outcomes](#-key-learning-outcomes)
- [Future Enhancements](#-future-enhancements)

---

## 📖 Executive Summary

This project showcases the end-to-end design, implementation, and deployment of a production-ready, fault-tolerant, and auto-scaling **3-Tier Web Application (WordPress stack)** hosted on **Amazon Web Services (AWS)** in the **Asia Pacific (Mumbai) `ap-south-1` region**.

Built strictly adhering to the **AWS Well-Architected Framework**, the architecture decouples Presentation, Application, and Data tiers across multiple Availability Zones to ensure zero single point of failure (SPOF), elastic capacity management, defense-in-depth security, and sub-second latency.

### 🌟 Key Highlights
- **High Availability & Redundancy**: Multi-AZ distribution across `ap-south-1a`, `ap-south-1b`, and `ap-south-1c`.
- **Elastic Scalability**: EC2 Auto Scaling dynamically scales compute instances based on workload demand.
- **End-to-End Encryption**: Managed SSL/TLS termination at the Application Load Balancer via AWS Certificate Manager (ACM).
- **Network Isolation**: Strict subnet tiering (Public, Private Compute, Isolated DB) preventing direct internet exposure to database and backend instances.
- **Automated Observability**: Centralized log streaming with Amazon CloudWatch and automated alert notifications via Amazon SNS.

---

## 🏗 System Architecture

### High-Level Architecture Diagram

The diagram below illustrates the complete 3-Tier topology built with official AWS architectural standards:

![AWS 3-Tier Architecture Diagram](architecture/architecture-diagram.png)

---

### Architecture Flow Diagram

```mermaid
flowchart TD
    subgraph ClientLayer["🌐 Client / Edge Layer"]
        User(["👤 Web Users"])
        R53["🧭 Amazon Route 53<br><code>wordpress.kunalcloud.shop</code>"]
        ACM["🔒 AWS Certificate Manager (ACM)<br><code>*.kunalcloud.shop (SSL/TLS)</code>"]
    end

    subgraph AWSCloud["☁️ AWS Cloud — Region: ap-south-1 (Mumbai)"]
        subgraph VPC["🌐 Amazon VPC (10.0.0.0/16)"]
            IGW["🚪 Internet Gateway (IGW)"]

            subgraph PublicSubnets["🟢 Tier 1: Public Subnets (AZ-a, AZ-b)"]
                ALB["⚖️ Application Load Balancer<br><code>wordpress-load-balancer</code><br>Port 80 (Redirect) & Port 443 (HTTPS)"]
            end

            subgraph PrivateAppSubnets["🟡 Tier 2: Private Application Subnets (AZ-a, AZ-b, AZ-c)"]
                TG["🎯 Target Group<br><code>wordpress-target-group</code><br>Health Check: / HTTP 200"]
                ASG["⚙️ Auto Scaling Group<br><code>wordpress-autoscaling</code> (Min: 1, Desired: 2, Max: 3)"]
                EC2_1["💻 EC2 Instance 1<br>Apache HTTPD + PHP + WordPress"]
                EC2_2["💻 EC2 Instance 2<br>Apache HTTPD + PHP + WordPress"]
                NAT["🔄 NAT Gateway / Outbound Routing"]
            end

            subgraph PrivateDBSubnets["🔴 Tier 3: Isolated DB Subnets (AZ-a, AZ-b)"]
                RDS[("🗄️ Amazon RDS MySQL 8.4<br><code>wordpress-db-instance</code><br>Port 3306 (Private Only)")]
            end
        end

        subgraph Monitoring["📊 Observability & Alerting"]
            CW["📈 Amazon CloudWatch<br>Logs & Metrics"]
            SNS["🔔 Amazon SNS<br>Notification Topic"]
        end
    end

    %% Client Ingress Flow
    User -->|DNS Lookup: wordpress.kunalcloud.shop| R53
    R53 -->|Alias to ALB DNS| ALB
    ACM -.->|Provides SSL Certificate| ALB
    User -->|HTTPS Request (Port 443)| IGW
    IGW --> ALB

    %% Tier 1 to Tier 2
    ALB -->|Forward via Target Group| TG
    TG --> EC2_1
    TG --> EC2_2
    ASG -->|Manages Capacity| EC2_1
    ASG -->|Manages Capacity| EC2_2
    EC2_1 -.->|Outbound Package Updates| NAT
    EC2_2 -.->|Outbound Package Updates| NAT
    NAT --> IGW

    %% Tier 2 to Tier 3
    EC2_1 ==>|Encrypted SQL Query (Port 3306)| RDS
    EC2_2 ==>|Encrypted SQL Query (Port 3306)| RDS

    %% Monitoring Flow
    EC2_1 -.->|System & Access Logs| CW
    EC2_2 -.->|System & Access Logs| CW
    RDS -.->|Error & Query Logs| CW
    ALB -.->|Health & Request Metrics| CW
    CW -->|Trigger Alarm on Threshold| SNS
    SNS -->|Send Alert Email/SMS| User
```

---

## 🏛 3-Tier Architecture Breakdown

```
+-------------------------------------------------------------------------------+
|                      TIER 1: PRESENTATION & INGRESS                           |
|       Route 53 DNS  -->  ACM SSL Certificate  -->  Application Load Balancer   |
+-------------------------------------------------------------------------------+
                                      |
                                      v
+-------------------------------------------------------------------------------+
|                      TIER 2: APPLICATION & COMPUTE                            |
|    EC2 Auto Scaling Group  -->  Apache HTTPD + PHP  -->  WordPress Core       |
+-------------------------------------------------------------------------------+
                                      |
                                      v
+-------------------------------------------------------------------------------+
|                      TIER 3: DATABASE & PERSISTENCE                           |
|      Amazon RDS MySQL 8.4 Engine (Multi-AZ / Private Subnet Isolation)        |
+-------------------------------------------------------------------------------+
```

### Tier 1: Presentation & Ingress Tier (Web Layer)
- **Amazon Route 53**: Hosts the public DNS zone `kunalcloud.shop`. An **Alias A-Record** routes traffic from `wordpress.kunalcloud.shop` to the Application Load Balancer with zero routing latency.
- **AWS Certificate Manager (ACM)**: Manages an automated, auto-renewing wildcard SSL/TLS certificate (`*.kunalcloud.shop`) to provide end-to-end in-transit encryption.
- **Application Load Balancer (ALB)**:
  - **Name**: `wordpress-load-balancer`
  - **Scheme**: Internet-Facing
  - **Listeners**:
    - `HTTP:80` → Configured with an HTTP 301 redirect rule to automatically forward requests to `HTTPS:443`.
    - `HTTPS:443` → Terminates SSL and forwards clean traffic to `wordpress-target-group`.
  - **Availability Zones**: Multi-AZ deployment across `ap-south-1a` and `ap-south-1b`.

### Tier 2: Application & Compute Tier (App Layer)
- **EC2 Launch Template**: Standardizes compute deployment running **Amazon Linux 2023** (`t3.micro`), pre-installed with Apache HTTP Server (`httpd`), PHP 8.x runtime, MariaDB client, and configured WordPress application bundle.
- **EC2 Auto Scaling Group (ASG)**:
  - **Name**: `wordpress-autoscaling`
  - **Capacity Configuration**: Minimum = 1, Desired = 1–2, Maximum = 3 instances.
  - **Health Checks**: EC2 + ELB Health Checks with grace period to automatically replace unhealthy instances.
  - **Distribution**: Balanced instance placement across `ap-south-1b` and `ap-south-1c`.
- **Target Group (`wordpress-target-group`)**:
  - Target Type: `Instance`
  - Protocol & Port: `HTTP:80`
  - Health Check: Path `/` expecting HTTP `200` / `302` response codes with continuous polling.

### Tier 3: Database & Persistence Tier (Data Layer)
- **Amazon RDS for MySQL**:
  - **DB Identifier**: `wordpress-db-instance`
  - **Engine**: MySQL Community 8.4.x
  - **Instance Class**: `db.t3.micro`
  - **Database Name**: `wordpress`
  - **Security Isolation**: `Internet access gateway: Disabled`. Placed strictly inside a dedicated Private DB Subnet Group, accessible only via port 3306 from the EC2 Application Security Group.

---

## 🛠 AWS Services Utilized

| AWS Service | Category | Purpose in Architecture |
| :--- | :--- | :--- |
| **Amazon VPC** | Networking | Isolated virtual cloud network spanning public and private subnets |
| **Amazon Route 53** | DNS Management | Global DNS resolution and latency-optimized alias routing |
| **AWS Certificate Manager** | Security & Compliance | Provisioning and managing SSL/TLS certificates |
| **Application Load Balancer** | Traffic Management | Layer 7 load balancing, SSL offloading, and health routing |
| **Amazon EC2** | Compute | Elastic compute capacity running the Apache/PHP WordPress stack |
| **Auto Scaling Groups** | Elasticity & Availability | Automated scaling and auto-healing of compute instances |
| **Amazon RDS** | Managed Database | Fully managed MySQL database engine with automated backups |
| **Amazon CloudWatch** | Observability | Real-time metric tracking, alarm thresholds, and database log streams |
| **Amazon SNS** | Notification Service | Real-time alerts on scaling actions and alarm triggers |
| **AWS IAM** | Identity & Access | Role-based least privilege permissions for EC2 and logging |
| **Security Groups & NACLs** | Network Security | Virtual stateful firewalls controlling ingress and egress traffic |

---

## 🔒 Network & Security Architecture

### VPC & Subnet Topology

```
VPC: 10.0.0.0/16 (Region: ap-south-1 Mumbai)
├── Public Subnet AZ-a  (10.0.1.0/24)  ---> ALB Ingress & Internet Gateway (IGW)
├── Public Subnet AZ-b  (10.0.2.0/24)  ---> ALB Ingress & Internet Gateway (IGW)
├── App Subnet AZ-a     (10.0.10.0/24) ---> EC2 Auto Scaling & NAT Gateway Outbound
├── App Subnet AZ-b     (10.0.11.0/24) ---> EC2 Auto Scaling & NAT Gateway Outbound
├── DB Subnet AZ-a      (10.0.20.0/24) ---> RDS Primary Database (Isolated)
└── DB Subnet AZ-b      (10.0.21.0/24) ---> RDS Secondary / Standby (Isolated)
```

### Security Group Chaining Matrix

A **Zero-Trust defense-in-depth** model is enforced where each tier only accepts traffic originating directly from the tier immediately preceding it:

| Security Group | Source / Destination | Protocol | Port | Description |
| :--- | :--- | :---: | :---: | :--- |
| **`ALB-SG`** *(Inbound)* | `0.0.0.0/0` (Internet) | TCP | 80 | Public HTTP Web Traffic (Auto-redirected) |
| **`ALB-SG`** *(Inbound)* | `0.0.0.0/0` (Internet) | TCP | 443 | Public HTTPS Web Traffic |
| **`ALB-SG`** *(Outbound)* | `App-SG` | TCP | 80 | Forward filtered traffic to Target Group |
| **`App-SG`** *(Inbound)* | `ALB-SG` | TCP | 80 | Allow HTTP traffic **strictly from ALB** |
| **`App-SG`** *(Inbound)* | `Admin-IP / Bastion` | TCP | 22 | Secure SSH Administration |
| **`App-SG`** *(Outbound)* | `RDS-SG` | TCP | 3306 | Allow MySQL database transactions |
| **`RDS-SG`** *(Inbound)* | `App-SG` | TCP | 3306 | Allow MySQL connection **only from EC2 Instances** |
| **`RDS-SG`** *(Outbound)* | None / Default Deny | — | — | Database has zero direct outbound routes |

> [!IMPORTANT]
> The database has **no public IP** and **no route to the Internet Gateway**. Direct access from the outside internet is physically impossible.

---

## 📊 Observability, Logging & Alerting

1. **Centralized CloudWatch Logs**:
   - DB instance logs stream directly to CloudWatch: `/aws/rds/instance/wordpress-db-instance/error`.
   - EC2 system logs and Apache access/error logs monitored in real-time.
2. **CloudWatch Metrics & Alarms**:
   - Monitored metrics include `CPUUtilization > 75%`, `UnHealthyHostCount >= 1`, and `TargetResponseTime`.
3. **Amazon SNS Alerts**:
   - Integrated with CloudWatch alarms and Auto Scaling lifecycle hooks to notify DevOps engineers instantly via Email/SMS upon scale-out, scale-in, or unhealthy host events.

---

## 📸 Screenshots & Verification Gallery

All stages of the infrastructure have been verified and documented:

| Component | Verification Evidence |
| :--- | :--- |
| **1. Route 53 DNS Configuration** | ![Route 53](screenshoots/01-route53-hostzone.png) |
| **2. ACM SSL/TLS Certificate** | ![ACM Certificate](screenshoots/02-acm-certificate.png) |
| **3. Application Load Balancer** | ![Load Balancer](screenshoots/03-load-balancer.png) |
| **4. Auto Scaling Group** | ![Auto Scaling](screenshoots/04-auto-scalling-group.png) |
| **5. EC2 Instances Deployment** | ![EC2 Instances](screenshoots/05-ec2-instance.png) |
| **6. Amazon RDS MySQL Database** | ![RDS Database](screenshoots/06-rds-database.png) |
| **7. CloudWatch Logs Stream** | ![CloudWatch Logs](screenshoots/07-cloudwatch-logs.png) |
| **8. ALB Target Health Verification** | ![Target Health Check](screenshoots/08-health-check.png) |
| **9. Target Group Configuration** | ![Target Group](screenshoots/09-target-group.png) |
| **10. Live Web Application Output** | ![Application Output](screenshoots/10-output.png) |

---

## 🚀 Step-by-Step Deployment Guide

### 1. VPC & Networking Foundation
1. Create a custom VPC with CIDR `10.0.0.0/16`.
2. Provision 2 Public Subnets, 2 Private Application Subnets, and 2 Private Database Subnets across multiple AZs (`ap-south-1a`, `ap-south-1b`).
3. Attach an **Internet Gateway (IGW)** to the VPC and configure the public route table (`0.0.0.0/0` → `IGW`).
4. Provision **NAT Gateway** in the public subnet to allow private compute instances outbound internet access for packages and security updates.

### 2. Database Tier Setup (RDS MySQL)
1. Create a **DB Subnet Group** incorporating the private database subnets.
2. Launch an **Amazon RDS MySQL 8.4** instance with identifier `wordpress-db-instance`.
3. Set Storage, Master Username (`admin`), and assign the `RDS-SG` security group.
4. Connect via an EC2 bastion/application instance to initialize database credentials:

```bash
# Connect to RDS MySQL instance
mysql -h wordpress-db-instance.cdbmlufgqkjd.ap-south-1.rds.amazonaws.com -P 3306 -u admin -p

# Create database and application user with least privilege
CREATE DATABASE wordpress;
CREATE USER 'wpuser'@'%' IDENTIFIED BY 'YourSecurePasswordHere';
GRANT ALL PRIVILEGES ON wordpress.* TO 'wpuser'@'%';
FLUSH PRIVILEGES;
EXIT;
```

### 3. Application Tier & Launch Template
1. Create an **EC2 Launch Template** (`wordpress-launch-template`) with AMI `Amazon Linux 2023` and instance type `t3.micro`.
2. Add the User Data script to automate web server provisioning:

```bash
#!/bin/bash
# Update packages
dnf update -y

# Install Apache Web Server, PHP 8.x, and MySQL Client
dnf install -y httpd php php-mysqlnd php-gd php-xml php-mbstring mariadb105

# Start and enable Apache HTTPD
systemctl start httpd
systemctl enable httpd

# Download and deploy WordPress
cd /var/www/html
wget https://wordpress.org/latest.tar.gz
tar -xzf latest.tar.gz
cp -r wordpress/* .
rm -rf wordpress latest.tar.gz

# Configure file permissions
chown -R apache:apache /var/www/html
chmod -R 755 /var/www/html

# Restart Apache
systemctl restart httpd
```

### 4. Auto Scaling & Load Balancing
1. Create a **Target Group** (`wordpress-target-group`) with protocol `HTTP`, port `80`, and health check path `/`.
2. Create an **Application Load Balancer** (`wordpress-load-balancer`) spanning the public subnets.
3. Configure the **Auto Scaling Group** (`wordpress-autoscaling`):
   - Attach the Launch Template.
   - Set Minimum = 1, Desired = 1–2, Maximum = 3 instances.
   - Attach to `wordpress-target-group`.
   - Enable CloudWatch group metrics collection.

### 5. Route 53 DNS & ACM SSL/TLS
1. Request a public wildcard certificate in **AWS Certificate Manager (ACM)** for `*.kunalcloud.shop`.
2. Add DNS validation CNAME records to **Route 53**.
3. In ALB, create an `HTTPS:443` listener with the validated ACM SSL Certificate.
4. Configure an `HTTP:80` listener rule to redirect all requests to `HTTPS:443` (HTTP 301 Permanent Redirect).
5. In **Route 53**, create an **A-Record (Alias)** pointing `wordpress.kunalcloud.shop` to the ALB DNS name.

### 6. CloudWatch & SNS Notification Setup
1. Create an **Amazon SNS Topic** (`wordpress-alerts`) and subscribe your email/SMS endpoint.
2. In **CloudWatch Alarms**, configure triggers:
   - High CPU Utilization (`CPUUtilization > 75%` for 2 consecutive periods).
   - Unhealthy Target Alarm (`UnHealthyHostCount >= 1`).
3. Attach SNS actions to notify on `ALARM` state.

---

## ⚡ Challenges & Engineering Solutions

### 1. Multi-Tier Security Group Deadlocks
- **Challenge**: Overly permissive security groups create security vulnerabilities, while overly strict groups break inter-tier communication.
- **Solution**: Implemented **Security Group Chaining** (referencing Source Security Group IDs rather than CIDR blocks). `App-SG` only permits ingress from `ALB-SG`, and `RDS-SG` only permits ingress from `App-SG`.

### 2. WordPress Behind HTTPS Reverse Proxy (Redirect Loop)
- **Challenge**: When SSL terminates at the ALB, requests reach EC2 over HTTP:80. WordPress may generate HTTP redirect loops if unaware of the SSL termination.
- **Solution**: Configured Apache `X-Forwarded-Proto` header handling and set `FORCE_SSL_ADMIN` in `wp-config.php` to seamlessly recognize HTTPS client connections.

### 3. Graceful Auto-Scaling Instance Replacement
- **Challenge**: Terminating instances abruptly during scale-in causes user request drops.
- **Solution**: Enabled **Connection Draining (Deregistration Delay)** on the ALB Target Group (set to 300s), ensuring ongoing in-flight requests finish before EC2 shutdown.

### 4. Database Resilience in Isolated Subnets
- **Challenge**: DB instances in private subnets cannot fetch external updates or be reached directly for administrative scripts.
- **Solution**: Built secure provisioning workflows utilizing an internal application jump host inside the private subnet with NAT Gateway outbound routing.

---

## 🎓 Key Learning Outcomes

- [x] **Production Cloud Networking**: Mastery over VPC subnetting, Internet Gateways, NAT Gateways, Route Tables, and NACLs.
- [x] **High Availability Engineering**: Implementing active-active load balancing and multi-AZ fault tolerance.
- [x] **Elastic Infrastructure**: Designing dynamic Auto Scaling policies based on CloudWatch workload metrics.
- [x] **Enterprise Security**: Least-privilege IAM policies, Zero-Trust security groups, and automated SSL/TLS encryption.
- [x] **Managed Data Architecture**: Provisioning, securing, and maintaining Amazon RDS MySQL instances.
- [x] **Infrastructure Observability**: Real-time log aggregation and proactive alerting pipelines.

---

## 🔮 Future Enhancements

- [ ] **Content Delivery Network (CDN)**: Integrate **Amazon CloudFront** to cache static assets at edge locations globally.
- [ ] **Web Application Firewall (AWS WAF)**: Protect against Layer 7 attacks, SQL injection, and cross-site scripting (XSS).
- [ ] **Caching Layer**: Deploy **Amazon ElastiCache (Redis/Memcached)** to cache frequent database queries.
- [ ] **Infrastructure as Code (IaC)**: Automate the complete infrastructure provisioning using **Terraform** or **AWS CloudFormation / CDK**.
- [ ] **CI/CD Automation**: Implement an automated deployment pipeline using **GitHub Actions** and **AWS CodeDeploy**.

---

## 👨‍💻 Author & Acknowledgements

**Kunal** — *DevOps & Cloud Solutions Engineer*  
- **Project Domain**: `wordpress.kunalcloud.shop`
- **AWS Region**: `ap-south-1` (Mumbai)

---
*Developed with best practices according to the AWS Well-Architected Framework.*
