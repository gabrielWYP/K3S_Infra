# OCI Infrastructure as Code (Terraform)

This directory maps the entire Oracle Cloud Infrastructure (OCI) tenancy (`us-ashburn-1`) using **isolated Terraform root modules per compartment** and native Terraform `import {}` blocks (Terraform `>= 1.12`, tested on `1.15.8` with `oracle/oci ~> 9.15`).

## Directory Structure

```text
terraform/
├── README.md
├── AUDIT_UNUSED_RESOURCES.md          # Active vs. idle/unused inventory & alerts
└── compartments/
    ├── root/                          # Compartments, tenancy IAM policies, budget, root OCIR repo
    ├── prd/                           # VCN_PRD, subnets, IGW, RTs, SLs, Bronze/Silver buckets, policies
    ├── dev/                           # Empty scaffold ready for DEV / DEV/APP / DEV/DB workloads
    ├── oci-aa-demos/                  # Active K3S/Kuma/LB/NLB/ADB/Vault/Buckets + OKE/MySQL/API GW/Fn/VCNs
    ├── lab3-cloud/                    # VCN_LAB3, NAT/SGW/LPG, NSG, Bastion, FSS, Fn App, Stream, Logs
    └── demo1/                         # Empty VNC_DEMO1, IGW, RT, SL
```

### Why One State per Compartment?
Isolating state per compartment bounds blast radius and speeds up `terraform plan`. Cleaning up demo/lab compartments (`demo1`, `lab3-cloud`) or unused resources in `oci-aa-demos` will never touch tenancy governance (`root`) or `prd`.

## Remote State Backend

All compartments use Terraform's native `backend "oci"` on OCI Object Storage:
- **Bucket:** `bucketDemosWEB`
- **Namespace:** `id39lkzyqahe`
- **Region:** `us-ashburn-1`
- **State keys:** `state/<compartment>.tfstate`
- **Auth:** `ApiKey` via `~/.oci/config` (`DEFAULT` profile)

> **Security Warning:** `bucketDemosWEB` currently has 6 active bucket-wide Pre-Authenticated Requests (PARs) with `object = null` (including 3 `AnyObjectReadWrite` PARs). Terraform state files store resource attributes in plaintext. Revoke or restrict those PARs to app-specific prefixes, or migrate `backend "oci"` to a dedicated private bucket with zero PARs.

## Authentication Prerequisites

Terraform uses your local OCI CLI configuration (`~/.oci/config` with the `[DEFAULT]` profile and its PEM private key). Never commit `.pem`, `.key`, `*.tfvars`, or `*.tfstate*` files — they are ignored by [`.gitignore`](../.gitignore).

For `compartments/root`, copy `terraform.tfvars.example` to `terraform.tfvars` and set `budget_alert_recipients` before applying changes.

## Workflow: Importing Existing Resources into Remote State

Each compartment ships with `imports.tf` containing native `import {}` blocks for its existing OCI resources.

```bash
# 1. Pick a compartment (example: demo1)
cd terraform/compartments/demo1

# 2. Initialize backend & provider (requires write access to bucketDemosWEB for state locking)
terraform init

# 3. Preview imports and verify zero unexpected replacements/destroys
terraform plan

# 4. Commit the imported state to bucketDemosWEB (ONLY after reviewing the plan)
terraform apply
```

### Safety Guardrails Built Into HCL
- Critical stateful/active resources (`GABO_VM_ARM`, `Kuma_Monitor_v2`, `BV_Gabo_Free`, `Free_LB_gabo`, `nlb-wireguard`, `Prueba_DB_Gabo`, `VaultGabo`, `bucketDemosWEB`, `demoVCN`, and all compartments) have `lifecycle { prevent_destroy = true }`.
- OCI auto-applied `Oracle-Tags.CreatedBy` / `Oracle-Tags.CreatedOn` tags and bootstrap-only/secret attributes (`admin_password`, `secret_content`, `ssh_authorized_keys`, TLS certificate private keys) are excluded from drift via `lifecycle.ignore_changes`.
- Out-of-band / non-recreatable items (e.g., `Cert-Cloudflare` private key, `Backup_KVM`, `customImage-CLOUD`, orphaned Full Stack DR plans, and Identity Domain users/groups) are documented rather than destructively managed.

## CI Validation

[`.github/workflows/validate-terraform.yml`](../.github/workflows/validate-terraform.yml) enforces `terraform fmt -check -recursive terraform` and `terraform init -backend=false && terraform validate` across every compartment on pull requests touching `terraform/**`.
