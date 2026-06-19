# VMware vSphere Optimization & Lifecycle Auditor

[![Build Status](https://github.com/arcstar7/vmware-lifecycle-auditor/actions/workflows/main.yml/badge.svg)](https://github.com/arcstar7/vmware-lifecycle-auditor/actions)
[![PowerShell Gallery](https://img.shields.io/badge/PowerShell-5.1+-blue.svg)](https://microsoft.com/PowerShell)
[![VMware PowerCLI](https://img.shields.io/badge/PowerCLI-Required-green.svg)](https://developer.vmware.com/web/tool/powercli)

An enterprise-grade PowerShell orchestration module designed to audit VMware vCenter environments. Moving beyond basic operational checks, this tool calculates "Hidden Gold" metrics—translating technical debt, security sprawl, and oversized infrastructure directly into business risk and financial waste.

## 🏗️ Architecture & Business Value

### The Problem
In sprawling virtualized environments, rapid deployment often outpaces governance. This leads to silent capacity exhaustion (orphaned snapshots, oversized VMs), elevated security risks (unsupported legacy OS kernels), and critical operational blind spots (production systems missing backup policies).

### The Solution
`Invoke-VMwareLifecycleAudit` performs a read-only, high-speed scan of the vCenter infrastructure to identify:
* **Storage Waste:** Stale snapshots and disconnected media blocking automated DRS migrations.
* **Technical Debt:** Legacy operating systems (e.g., Server 2008/2012) and outdated VMware Tools.
* **Operational Risk:** Critical workloads missing required backup or replication tags.
* **License/Hardware Waste:** Highly over-provisioned VMs contributing to host imbalance and wasted Microsoft/VMware licensing.

The module outputs a structured object containing detailed arrays for engineering remediation, alongside an **Executive Summary Dashboard** mapping the exact percentages of technical debt and wasted compute resources.

---

## 📂 Repository Structure

```text
vmware-lifecycle-auditor/
│
├── .github/
│   └── workflows/
│       └── main.yml                        # CI/CD pipeline for Pester testing and linting
│
├── src/
│   └── VMwareLifecycleAuditor/
│       ├── VMwareLifecycleAuditor.psd1     # Module Manifest
│       └── VMwareLifecycleAuditor.psm1     # Core logic and vCenter orchestration
│
├── tests/
│   └── VMwareLifecycleAuditor.Tests.ps1    # Automated Pester Unit Tests
│
└── README.md
```
## 🚀 Usage Guide
This module is designed to be executed via a centralized automation server, scheduled task, or direct engineering invocation.

### 1. Installation
Clone the repository and import the module locally:

```powerShell
Import-Module .\src\VMwareLifecycleAuditor\VMwareLifecycleAuditor.psd1 -Force
```

### 2. Basic Execution
Run a standard audit against a vCenter server. You will be prompted for credentials if they are not passed via the $Credential parameter.

```powerShell
$AuditReport = Invoke-VMwareLifecycleAudit -vCenterServer "vcsa.corporate.local"
```

### 3. Customizing the Audit Thresholds
You can tune the strictness of the audit using custom thresholds to match organizational policies:

```powerShell
$AuditReport = Invoke-VMwareLifecycleAudit `
    -vCenterServer "vcsa.corporate.local" `
    -SnapshotAgeThreshold 14 `
    -OversizedvCPUThreshold 24 `
    -OversizedRAMThreshold 128
```

### 4. Reviewing the Executive Metrics
The script aggregates the findings into high-level properties easily digestible by IT leadership:

```powerShell
$AuditReport | Select-Object Exec_*
```
# Example Output:
# Exec_TechDebtPercentage : 23.4%
# Exec_HighRiskWorkloads  : 12
# Exec_WastedvCPU         : 184
# Exec_WastedRAM_GB       : 1024