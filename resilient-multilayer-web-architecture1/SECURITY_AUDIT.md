# Security Audit

Scope: `index.html` (main application), `user-data.sh` (including the embedded Flask test app), the documentation, and the images in this repository.

## Checks performed

| Check | Result |
|---|---|
| Hard-coded secrets (AWS keys, passwords, tokens, private keys) | None found in any file |
| Main app (`index.html`) | Static page: no JavaScript, no forms, no external scripts or requests, no inline secrets. Low risk. |
| Hard-coded IP addresses or AWS account IDs | None found |
| Static analysis of the embedded Python app (Bandit) | Only low-severity notes, all reviewed (see below) |
| Command injection | Not exploitable: every `subprocess` call uses fixed arguments with no user input |
| Template injection (SSTI) | Not exploitable: `hostname` is passed as a template variable and auto-escaped, not concatenated into the template |
| Private information in screenshots | The load-test screenshot that showed an instance hostname was left out of the repository |
| Files in the repo that should not be public (`.pem`, `.env`, state files) | None; `.gitignore` blocks them |

No secrets or active breach were found. The items below are hardening recommendations. They matter mainly if the app is reachable from the public internet.

## Findings and recommendations

| # | Severity | Finding | Recommendation |
|---|---|---|---|
| 1 | Medium | The test app is reachable on ALB listener `8080`, and `/increase_load` and `/cancel_load` are unauthenticated and use GET. Anyone who can reach the app can start a CPU stress test (self-inflicted denial of service and extra scaling cost). A GET request can also be triggered from another web page. | Restrict the `alb-sg` rule for port 8080 to your own IP, use POST, add a token or basic auth, add a WAF rate limit, or remove the `8080` listener outside demos. |
| 2 | Medium | `CORS(app)` allows any origin to call the API. | Remove CORS (the page is same-origin) or restrict it to your own domain. |
| 3 | Medium | Flask's built-in development server is used on `0.0.0.0:8080`. | Run the app with `gunicorn` behind the ALB. Keep `app-sg` (ports 80 and 8080) open to the ALB security group only, so the instances are never exposed directly. |
| 4 | Low | Traffic is plain HTTP. | Add an HTTPS listener on the ALB with an ACM certificate and redirect HTTP to HTTPS. |
| 5 | Low | Python packages are installed without version pins. | Pin versions (`flask==x.y.z`, etc.) so a future release cannot change the deployment. |
| 6 | Low | The EPEL 7 release package is installed from a URL. This only suits Amazon Linux 2 / CentOS 7 style images. | Verify the AMI, or bake a custom AMI with `stress` preinstalled and drop the runtime download. |
| 7 | Low | The page displays the instance hostname (internal DNS name). | Acceptable for a demo; remove it for production-facing pages. |
| 8 | Info | The app is started with `nohup` and does not restart after a reboot. | Use a `systemd` service. The Auto Scaling Group also replaces unhealthy instances. |
| 9 | Info | `pkill stress` stops every process named `stress` on the host. | Terminate the stored process handle instead. |
| 10 | Info | User data is readable by anyone with `ec2:DescribeInstanceAttribute`. | There are no secrets in it today. Keep it that way; use Secrets Manager or SSM Parameter Store for any future secrets. |

## Recommended AWS-side controls

- Place instances in private subnets with no public IP (already in the design).
- `alb-sg`: 80 from the internet; 8080 (test app) only from your own IP. `app-sg`: 80 and 8080 from `alb-sg` only. No SSH; use SSM Session Manager.
- Require IMDSv2 in the launch template (`HttpTokens=required`).
- Encrypt EFS and EBS volumes.
- Enable ALB access logs, VPC Flow Logs and CloudTrail.
- Enable AWS WAF with rate limiting on the ALB.

## Before you push to GitHub

1. Never commit `.pem` keys, `.env` files, Terraform state or AWS credentials (`.gitignore` already covers these).
2. Enable GitHub secret scanning and push protection on the repository.
3. Use only your own domain names; do not publish real account IDs or ARNs.
