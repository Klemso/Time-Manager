# Database Seeding Guide - Production Environment

This guide provides information about the automated production seeding process used to populate the Time Manager database with a realistic business structure.

**⚠️ PRODUCTION ENVIRONMENT: Use strong passwords and real company email addresses.**

## Overview

The production seed (`./scripts/seed/seed-database.sh prod`) creates a realistic corporate environment with:
- **1 System Administrator** (Superuser)
- **3 Professional Teams** (Finance, Engineering, Operations)
- **19 Users** (Managers & Employees)
- **Standardized Work Patterns** (Simulated historical data)

## 🔑 Default Credentials

**⚠️ CRITICAL: CHANGE THESE PASSWORDS IMMEDIATELY AFTER DEPLOYMENT**

### System Administrator
- **Username**: `admin`
- **Password**: `CHANGE_THIS_PASSWORD_IMMEDIATELY`
- **Email**: `admin@yourcompany.com`

### Managers
- **Password**: `SecureManager2024!`
- **Users**:
  - `robert.chen` (Finance)
  - `maria.rodriguez` (Engineering)
  - `david.thompson` (Operations)

### Employees
- **Password**: `SecureEmployee2024!`
- **Format**: `firstname.lastname` (e.g., `jennifer.white`, `alex.garcia`)

## Generated Business Structure

### 1. Finance & Accounting
- **Manager**: Robert Chen
- **Function**: Financial planning, budgeting, reporting.
- **Team Size**: 5 Employees

### 2. Engineering & Development
- **Manager**: Maria Rodriguez
- **Function**: Software development, architecture, infrastructure.
- **Team Size**: 5 Employees

### 3. Operations & Support
- **Manager**: David Thompson
- **Function**: Business operations, customer support, optimization.
- **Team Size**: 3 Employees

## How to Run

```bash
# From project root
./scripts/seed/seed-database.sh prod
```

This command will:
1. **Check** if Docker containers are running.
2. **Create** the professional structure (Users, Teams).
3. **Generate** 6 months of historical clock entries based on standard work hours (roughly 9:00 - 18:00).