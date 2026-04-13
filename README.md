# M365 Security Watchdog 🛡️

A containerized microservice built to continuously monitor Microsoft 365 (Entra ID) for legacy MFA vulnerabilities. 

## Architecture
* **Scripting:** PowerShell 
* **Authentication:** Microsoft Graph API (Client Credentials Flow / Service Principal)
* **Alerting:** Slack Webhooks
* **Containerization:** Docker (Alpine base image for minimal footprint)
* **Automation:** Linux Cronjob

## How it works
The service authenticates securely via an Azure App Registration, scans all active users in the tenant, and validates their Per-User MFA status. If an active user is found without MFA enabled, it fires a formatted JSON payload to a dedicated Slack channel.

## Usage
1. Clone the repository.
2. Rename `.env.example` to `.env` and insert your Azure App keys and Slack webhook.
3. Build the image: `docker build -t m365-watchdog:latest .`
4. Run the container: `docker run --rm --env-file .env m365-watchdog:latest`
