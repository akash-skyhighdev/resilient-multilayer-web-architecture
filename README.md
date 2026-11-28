# The Resilient Multi-Layer Web Architecture

A highly available, auto-scaling, multi-tier web application on AWS. Traffic enters through an Application Load Balancer and is served by EC2 instances running across two Availability Zones, with shared storage on Amazon EFS.

## Architecture

![AWS architecture diagram](resilient-multilayer-web-architecture1/architecture.png)

- **VPC** with two Availability Zones, each with a public and a private subnet
- **Internet Gateway** and **Application Load Balancer** in the public subnets
- **Auto Scaling Group** of EC2 instances in the private subnets
- **NAT Gateway** for outbound-only internet access from the private subnets
- **Amazon EFS** for shared storage

![VPC layout](resilient-multilayer-web-architecture1/vpc-diagram.png)

## Application

The project runs two applications behind the load balancer.

| Application | Port | File |
|---|---|---|
| Main application | 80 | [`index.html`](index.html) |
| Test application (CPU load demo) | 8080 | [`user-data.sh`](user-data.sh) |

**Main application**
![Main application](resilient-multilayer-web-architecture1/main-app-landing.png)

**Test application**
The test application lets you increase CPU load on an instance with one click, so you can watch the Auto Scaling Group add instances, and cancel it to scale back in.

![Test application header](resilient-multilayer-web-architecture1/test-app-header.png)
![Test application footer](resilient-multilayer-web-architecture1/test-app-footer.png)

## Deploy

1. Create the VPC with two public and two private subnets, an Internet Gateway and a NAT Gateway.
2. Create a Launch Template and paste [`user-data.sh`](user-data.sh) into its user data. Serve [`index.html`](index.html) on port 80.
3. Create two target groups (ports 80 and 8080) and an Application Load Balancer with a listener for each.
4. Create an Auto Scaling Group in the private subnets from the Launch Template and attach both target groups.
5. Open `http://<load-balancer-dns-name>` for the main app and `http://<load-balancer-dns-name>:8080` for the test app.

## Security

No keys, passwords or credentials are stored in this repository. The test application is a demo with unauthenticated load buttons, so keep port 8080 limited to your own IP. Details are in [`SECURITY_AUDIT.md`](SECURITY_AUDIT.md).

## Files

| File | Description |
|---|---|
| `index.html` | Main application page |
| `user-data.sh` | EC2 Launch Template user data for the test application |
| `architecture.png`, `architecture.svg` | Architecture diagram |
| `vpc-diagram.png` | VPC and subnet layout |
| `main-app-landing.png`, `test-app-footer.png` | Application screenshots |
| `SECURITY_AUDIT.md` | Security review |

---
Powered by **SkyHigh Dev
