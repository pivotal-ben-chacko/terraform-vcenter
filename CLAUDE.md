# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Terraform configuration for provisioning and managing VMware vSphere infrastructure. The project uses the HashiCorp vSphere provider to interact with a vCenter server.

## Core Commands

### Initialization
```bash
terraform init
```
Initialize Terraform and download the vSphere provider. Run this first or after modifying provider configuration.

### Planning and Applying Changes
```bash
terraform plan
```
Preview changes before applying them.

```bash
terraform apply
```
Apply the configuration to create/update infrastructure.

```bash
terraform apply -auto-approve
```
Apply without interactive confirmation.

### Destruction
```bash
terraform destroy
```
Destroy all managed infrastructure.

### State Management
```bash
terraform state list
```
List all resources in the state.

```bash
terraform state show <resource>
```
Show detailed state for a specific resource.

```bash
terraform refresh
```
Reconcile state with actual infrastructure.

### Validation and Formatting
```bash
terraform validate
```
Validate the configuration syntax.

```bash
terraform fmt
```
Format all `.tf` files to canonical style.

## Configuration Structure

- `providers.tf`: vSphere provider configuration and version constraints
- `variables.tf`: Variable declarations with defaults for datacenter, datastore, resource pool, network, template, and VM names
- `terraform.tfvars`: Variable values for vSphere authentication and server details (contains sensitive credentials)

## vSphere Provider Configuration

The provider is configured to connect to a vCenter server with:
- `allow_unverified_ssl = true` - Required for self-signed certificates
- vSphere provider version constraint: `~> 2.0`

Authentication credentials are passed via variables defined in `terraform.tfvars`.

## Important Notes

- The `terraform.tfvars` file contains sensitive credentials and should not be committed to version control. Consider using environment variables (`TF_VAR_*`) or encrypted secrets management instead.
- The configuration expects a vSphere environment with specific resources (datacenter, datastore, cluster, network, template) that match the variable defaults or provided values.
- Self-signed SSL certificates are allowed by default; adjust `allow_unverified_ssl` for production environments with proper certificates.
