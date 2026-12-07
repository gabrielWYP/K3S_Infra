# OCI Tenancy Audit — Active vs. Unused / Idle Resources

**Audit Date:** 2026-12-07
**Region:** `us-ashburn-1` (`IAD`, single subscribed region)
**Namespace:** `id39lkzyqahe`
**Discovery Method:** Read-only OCI CLI inventory across all 6 top-level compartments and 4 subcompartments (`PRD/APP`, `PRD/DB`, `DEV/APP`, `DEV/DB`).

---

## Urgent Alerts

### 1. Autonomous Database Free Tier Reclamation in 7 Days
- **Resource:** `Prueba_DB_Gabo` (`ocid1.autonomousdatabase.oc1.iad.anuwcljsiftoztqactw62u2jivlg35skzeqaua6w6xtwz6bdzxygm64ue4va`) in `OCI-AA-DEMOS`
- **Status:** `AVAILABLE`, Always Free (`1 ECPU`, `20 GB`, `23ai`)
- **Scheduled Reclamation:** `2026-12-14T19:49:43Z`
- **Action:** Run a query or connection against the database before **2026-12-14** if you still need it (e.g., Vocational Test / apps), or export its data before Oracle automatically reclaims it.

### 2. Terraform State Bucket Security Risk (`bucketDemosWEB`)
- **Resource:** `bucketDemosWEB` in `OCI-AA-DEMOS` (`NoPublicAccess`, `Versioning: Enabled`, ~8.79 GB / 13,578 objects)
- **Risk:** There are **6 active bucket-wide Pre-Authenticated Requests (PARs)** (`object = null`, granting access to every prefix including `state/*.tfstate`):
  - `LAB_ULIMA` — `AnyObjectReadWrite` (expires `2027-01-15`)
  - `VM_CLOUD` — `AnyObjectReadWrite` (expires `2028-07-13`)
  - `URL_TESIS` — `AnyObjectReadWrite` (expires `2029-06-13`)
  - `URL_VISUALIZER` — `AnyObjectRead` (expires `2035-02-15`)
  - `URL_READ_SENTIMENT` — `AnyObjectRead` (expires `2041-03-14`)
  - `SubidaRaspberryPI` — `AnyObjectWrite` (expires `2026-12-25`)
- **Recommendation:** Revoke unused PARs, recreate required app PARs scoped to their specific prefixes (`ikigais/`, `sentiment_analysis/`, etc.), or migrate Terraform state to a dedicated private bucket with zero PARs.

### 3. Degraded Load Balancer Backend (`redes-failover`)
- **Resource:** `Free_LB_gabo` (`157.151.165.226`) backend set `redes-failover` is reporting health status `WARNING` (`10.0.2.30:30090` primary, `10.200.10.100:80` backup). Primary K3S backend (`Gabo_K3S_Backend` -> `10.0.2.30:30080`) is `OK`.

---

## Active Core Infrastructure (DO NOT DELETE)

All active production workloads live inside **`OCI-AA-DEMOS` / `demoVCN` (`10.0.0.0/16`)**:

| Resource | Type | Details | Role |
|---|---|---|---|
| `GABO_VM_ARM` | Compute (`VM.Standard.A1.Flex`) | 4 OCPU, 24 GB RAM, `10.0.2.30` (`PrivateSubnet1`), `NSG-SO` | Primary K3S cluster host + WireGuard gateway |
| `BV_Gabo_Free` | Block Volume | 106 GB, attached to `GABO_VM_ARM` (`/dev/oracleoci/oraclevdb`) | Persistent storage for K3S workloads |
| `Kuma_Monitor_v2` | Compute (`VM.Standard.E2.1.Micro`) | 1 OCPU, 1 GB RAM, `10.0.1.239` / `150.136.111.231` (`PublicSubnet1`) | Uptime Kuma monitoring |
| `Free_LB_gabo` | Flexible Load Balancer | `157.151.165.226` (`IP_Gabo_Nueva`), 10 Mbps, `NSG_LB`, TLS (`Cert-Cloudflare`) | Public HTTPS/HTTP ingress for K3S (`10.0.2.30:30080`) |
| `nlb-wireguard` | Network Load Balancer | `150.136.230.57`, UDP `51820`, `nsg-nlb-wireguard` | WireGuard VPN ingress (`10.0.2.30:51820`) |
| `Prueba_DB_Gabo` | Autonomous Database | Always Free DW `23ai`, `20 GB`, `Connection_Gabo_ADB` | Shared Oracle DB (reclamation alert above) |
| `VaultGabo` + `Secrets_AES_Gabo` + `Secret_for_ADB` | KMS / Vault | HSM AES-256 key encrypting ADB secret | Secret store for `Connection_Gabo_ADB` |
| `bucketDemosWEB` | Object Storage | ~8.79 GB, 13,578 objects, versioning enabled | App assets (`audit/`, `ikigais/`, `sentiment_analysis/`, etc.) + TF state |
| `demoVCN`, `PublicSubnet1`, `PrivateSubnet1`, `IGW_DEMOVCN`, `NAT_Subnet`, `SERVICE_DEMOVCN` | VCN Core | `10.0.0.0/16`, `10.0.1.0/24`, `10.0.2.0/24` | Core network foundation |
| `BastionFreeV2` | OCI Bastion | Targets `PublicSubnet1` (`0.0.0.0/0` allow-list — tighten to your IP) | On-demand SSH jump access |
| `Budget_Mensual` | Budget (`root`) | \$15/month on `OCI-AA-DEMOS`, 50% actual alert | Cost guardrail |

---

## Billing Cleanup Completed (2026-12-07)

The following unused paid resources (verified via OCI Usage API as the only non-zero cost items outside `bucketDemosWEB` overflow) were deleted and removed from Terraform:

- `customImage-CLOUD` (`OCI-AA-DEMOS`, Custom Image Storage — S/ 0.4518 PEN in Nov 2026)
- `miApi` + `ApiFrutas` (`OCI-AA-DEMOS`, API Gateway — S/ 0.1960 PEN in Nov 2026, S/ 0.0202 PEN in Dec 2026)
- `misapis` (`OCI-AA-DEMOS`, public OCIR repo — S/ 0.0699 PEN in Nov 2026)
- `frutas/frutas` (`root`, OCIR repo — S/ 0.0044 PEN in Nov 2026)
- `gabo-repo/nginx` (`OCI-AA-DEMOS`, OCIR repo — S/ 0.0030 PEN in Nov 2026)
- `FS_ULIMA` + `/FSULIMA` export + `MountTarget-20251025-2337-19` (`LAB3_CLOUD`, File Storage — non-Free-Tier service)

With `customImage-CLOUD` (~9.68 GB) and the 3 OCIR repos (~1.7 GB) removed, `bucketDemosWEB` (~8.79 GB) falls back under the 10 GB Standard Object Storage free allocation.

---

## Unused / Idle / Leftover Resources by Compartment

### 1. `OCI-AA-DEMOS` (Remaining Cleanup Potential)

| Resource(s) | Type | Evidence of Inactivity / Cost / Risk | Cleanup Priority |
|---|---|---|---|
| `K8S_Gabo_Basic` + `GaboPool` + `oke-vcn-quick-K8S_Gabo_Basic-1f1269455` | OKE Cluster + Node Pool + full VCN (3 subnets, IGW, NAT, SGW, 2 RTs, 3 SLs, Floating IP `150.230.187.186`) | `GaboPool` has **`size = 0`** (0 worker nodes since Dec 2025); cluster is idle | **High** (removes ~14 unused network/K8s resources + reserved IP) |
| `mysql20251026170436` | MySQL HeatWave (`MySQL.Free`) | State is **`INACTIVE`** (stopped), `50 GB`, description `"Prueba de Heatwave"`, still generating daily automatic backups | **Medium** (clutters `PrivateSubnet1` + backup retention) |
| `MiApp` + `frutas` Function + `LogFrutas` | Functions + Log | Nov 2025 demo leftover (API Gateway `miApi` and OCIR repo `frutas/frutas` already deleted) | **Medium** |
| `VCN_DEV` + `SN_Privada_01` + `LP-GW` + `LPG_PRD_DEV` + `Route Table PRivado` | VCN (`50.1.0.0/16`) + Subnet + Peering | 0 workloads; uses non-RFC1918 CIDR `50.1.0.0/16` | **Medium** |
| `LAB2_CLOUD` (`10.0.3.0/24`) + `Lab2-DR-Recovery` (`10.0.4.0/24`) + `LAB2_SL` | Subnets + Security List in `demoVCN` | 0 workloads (Oct 2025 lab leftovers) | **Medium** |
| `StorageBucket-Pasivo` | Object Storage Bucket | **0 objects / 0 bytes** | **Low** |
| `gabo-repo-publico/my-sql` | OCIR Container Repo | **PUBLIC** repo with **0 images** | **Low** |
| `ig-quick-action-NSG` | Network Security Group | Not attached to any VNIC or LB | **Low** |
| `Ulima` | OCI Queue | Created `2025-10-31` for university lab | **Low** |
| `MLOPS_Mango_Destilation` | Data Science Project | Created `2025-12-20`, empty project container | **Low** |
| `Plan Final Maestro` (`ACTIVE`) & `Plan-Non-Moving` (`NEEDS_ATTENTION`) | Full Stack DR Plans | Orphaned — parent DR Protection Groups no longer exist (`dr-protection-group list` returns 0) | **Low** (delete via Console/CLI) |
| `lb_2025-1009-2105_error` & `Default_Group_2025-1009-2053` (`LB_WEB`) | OCI Logging | Point to deleted Load Balancer OCIDs | **Low** |
| `EncryptionKeyGabo` (RSA-2048 HSM in `VaultGabo`) | KMS Key | Not referenced by any bucket, volume, or secret (only `Secrets_AES_Gabo` is used) | **Low** (KMS keys require scheduled deletion) |

### 2. `LAB3_CLOUD` (Entire Compartment Unused — 0 Compute Instances)
University exercise compartment (`Compartment para el ejercicio 3 del lab3`, created Oct–Nov 2025) with **zero running VMs** (`FS_ULIMA`, export, and mount target already deleted):
- `VCN_LAB3` (`70.1.0.0/16` — non-RFC1918) + `LAB3_Publica` + `LAB3_Privada` + `IGW_LAB3` + `NGW_LAB3` (reserved IP `129.153.225.61`) + `SWG_LAB3` + `LPG_LAB3` (peered to `demoVCN`) + `NSG-LAB3` (25 rules) + 2 custom RTs + `SL_PRIVADO`
- `BastionULIMAV2` (open `0.0.0.0/0` allow-list, 0 target VMs)
- `LAB_4_Functions` (0 functions deployed)
- `ulima` Stream (`1 partition`, `48h` retention)
- `Default_Group_2025-1025-1820` + `lb_2025-1025-1813_error` (references a deleted LB)

> Note: Remove `LPG_LAB3` route/peering from `demoVCN` (`Demo-RT-Private`) and the `VCN_LAB3` ACL entry from `Prueba_DB_Gabo` (`whitelisted_ips`) before tearing down `LAB3_CLOUD`.

### 3. `DEMO1` (Entire Compartment Unused — Empty VCN)
- `VNC_DEMO1` (`80.1.0.0/16` — non-RFC1918), `IGW_DEMO1`, `RT_DEMO1_PUB`, `FW_DEMO1_PUB`. Zero subnets, zero workloads.

### 4. `PRD` (0 Compute Workloads)
- `Backup_KVM`: **47 GB** (`13 GB` unique) orphaned manual boot volume backup from `2025-09-13` (source boot volume deleted) — **safe to delete if no longer needed**.
- `Bronze` and `Silver` Object Storage buckets: **0 objects / 0 bytes** each.
- `VCN_PRD` (`30.1.0.0/16` — non-RFC1918) + `SN_PUB_01` + `SN_PRIV_01` + `Internet_Publico` + `RouteTableParaOCI` + `SL_PUBLICO` + `SL_PRIVADO`: zero workloads.
- `PRD/APP` and `PRD/DB` subcompartments: completely empty.

### 5. `DEV` (Empty)
- `DEV`, `DEV/APP`, and `DEV/DB`: zero cloud infrastructure resources (only Identity Domain users/groups/apps).

### 6. `root` (Tenancy-Level Leftover Policies)
- Legacy/demo policies worth reviewing once their workloads are retired: `Demo-Condition`, `Policy_DS`, `Policy_FN`, `Politica_Non_Moving`, `Politicas` (description `"Nose"`), `PoliticaAPIGW`, `K8S_AutoScaler_Policy`, `K8s-PVCs`. (`frutas/frutas` OCIR repo already deleted.)
