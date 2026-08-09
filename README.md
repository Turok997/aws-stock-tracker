# 📈 Serverless AWS Stock Tracker

![AWS](https://img.shields.io/badge/AWS-%23FF9900.svg?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Terraform](https://img.shields.io/badge/terraform-%235835CC.svg?style=for-the-badge&logo=terraform&logoColor=white)
![Python](https://img.shields.io/badge/python-3670A0?style=for-the-badge&logo=python&logoColor=ffdd54)
![GitHub Actions](https://img.shields.io/badge/github%20actions-%232671E5.svg?style=for-the-badge&logo=githubactions&logoColor=white)

A fully automated, serverless project on AWS designed to fetch daily stock prices (e.g., Lenovo, BYD, DroneShield, Lockheed Martin, SAP) and store them in a NoSQL database. The entire infrastructure is defined as Code (IaC) using Terraform and continuously deployed via GitHub Actions.

## 🏗️ Architecture

The following diagram illustrates the data flow and the provisioned AWS resources:

```mermaid
graph TD
    %% Styling
    classDef aws fill:#FF9900,stroke:#232F3E,stroke-width:2px,color:black;
    classDef github fill:#2088FF,stroke:#24292E,stroke-width:2px,color:white;
    classDef api fill:#00A1E0,stroke:#0077A0,stroke-width:2px,color:white;

    %% Nodes
    A[GitHub Actions Pipeline]:::github
    B(Amazon EventBridge<br>Cron: 18:00 UTC):::aws
    C{AWS Lambda<br>fetch_stocks.py}:::aws
    D[(Amazon DynamoDB<br>DailyStockPrices)]:::aws
    E[Yahoo Finance API]:::api

    %% Connections
    A -->|Terraform Apply| B
    A -->|Deploy/Update| C
    A -->|Provision| D
    B -->|Daily Trigger| C
    C -->|GET Ticker Data| E
    E -->|JSON Response| C
    C -->|PutItem| D
```

## 🚀 Features

* **Fully Serverless**: Utilizes AWS Lambda and DynamoDB within the AWS Free Tier, resulting in zero operational costs under normal usage.
* **Infrastructure as Code (IaC)**: The complete environment setup is codified in `main.tf` for full reproducibility.
* **CI/CD Pipeline**: Automated infrastructure updates and code deployments via GitHub Actions (including Infracost analysis).
* **Zero Dependencies**: The Python script exclusively relies on standard libraries (`urllib`, `json`) to keep the deployment package size as small as possible.

## 🗄️ Database Schema (DynamoDB)

The `DailyStockPrices` table uses the following structure to efficiently store time-series data:

* **`TickerSymbol`** (String) — **Partition Key**
  The unique identifier for the stock (e.g., `0992.HK`).
* **`Date`** (String) — **Sort Key**
  The ISO 8601 timestamp of the fetch operation (e.g., `2026-08-05T13:22:21.338476+00:00`).
* **`Price`** (Number)
  The retrieved market price mapped as a decimal (e.g., `26.28`).
* **`Currency`** (String)
  The currency in which the stock is traded (e.g., `HKD`).

## 🛠️ Deployment

1. **Prerequisites**: An active AWS Account (with Access Keys stored as GitHub Secrets).
2. **Push Event**: The GitHub Action is triggered automatically as soon as code or Terraform configuration changes are pushed to the `main` branch.
3. **Automation**: Terraform plans and applies the infrastructure changes, packages the Python script into a ZIP file, and updates the Lambda function accordingly.

## 📝 License & Maintenance
Developed for personal portfolio tracking. Market data is sourced from the public Yahoo Finance API.
