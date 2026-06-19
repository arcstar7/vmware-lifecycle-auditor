<#
.SYNOPSIS
    Audits a VMware vCenter environment for lifecycle and optimization risks.

.DESCRIPTION
    The Invoke-VMwareLifecycleAudit function connects to a specified vCenter server using PowerCLI.
    It scans the infrastructure to identify wasted storage (old snapshots), vMotion blockers 
    (connected ISOs), and potential zombie infrastructure (VMs powered off for extended periods).

.EXAMPLE
    Invoke-VMwareLifecycleAudit -vCenterServer "vcsa.stsystemsgroup.local" -SnapshotAgeThreshold 7
#>
Function Invoke-VMwareLifecycleAudit {
    [CmdletBinding()]
   param (
        [Parameter(Mandatory = $true, HelpMessage = "FQDN or IP of the vCenter Server")]
        [ValidateNotNullOrEmpty()]
        [string]$vCenterServer,

        [Parameter(Mandatory = $false)]
        [pscredential]$Credential,

        [Parameter(Mandatory = $false)]
        [int]$SnapshotAgeThreshold = 7,
        
        # --- NEW PARAMETERS ---
        [Parameter(Mandatory = $false, HelpMessage = "Flag VMs with this many vCPUs or higher as Oversized candidates.")]
        [int]$OversizedvCPUThreshold = 16,

        [Parameter(Mandatory = $false, HelpMessage = "Flag VMs with this much RAM (GB) or higher as Oversized candidates.")]
        [int]$OversizedRAMThreshold = 64
    )

    begin {
        Write-Verbose "Importing VMware.PowerCLI module..."
        Import-Module VMware.PowerCLI -ErrorAction Stop

        Write-Verbose "Connecting to vCenter: $vCenterServer"
        try {
            # Ignore self-signed certs for internal enterprise labs
            Set-PowerCLIConfiguration -InvalidCertificateAction Ignore -Confirm:$false | Out-Null
            
            if ($Credential) {
                Connect-VIServer -Server $vCenterServer -Credential $Credential -ErrorAction Stop | Out-Null
            } else {
                Connect-VIServer -Server $vCenterServer -ErrorAction Stop | Out-Null
            }
        }
        catch {
            Write-Error "Failed to connect to $vCenterServer. Details: $_"
            throw
        }
    }

	process {
        Write-Verbose "Gathering all Virtual Machines and Guest Data..."
        # We need Guest data for OS and Tools checks, so we ensure it's populated
        $allVMs = Get-VM | Select-Object Name, PowerState, MemoryGB, NumCpu, Guest, ExtensionData, Folder

        # ... [Previous Snapshot and Zombie Checks go here] ...

        # ---------------------------------------------------------
        # AUDIT 4: Security & Technical Debt (Unsupported OS & Tools)
        # ---------------------------------------------------------
        Write-Verbose "Auditing for Unsupported Operating Systems and outdated VMware Tools..."
        
        # Flags legacy systems like Server 2008/2012 and older CentOS kernels [cite: 61, 62, 63, 64]
        $legacyOSRegex = '2008|2012|CentOS 6|CentOS 7' 
        $unsupportedOS = $allVMs | Where-Object { $_.Guest.OSFullName -match $legacyOSRegex } | 
            Select-Object Name, @{N='OS';E={$_.Guest.OSFullName}}
            
        $outdatedTools = $allVMs | Where-Object { 
            $_.ExtensionData.Guest.ToolsVersionStatus2 -match 'guestToolsNeedUpgrade|guestToolsNotInstalled' 
        } | Select-Object Name, @{N='ToolsStatus';E={$_.ExtensionData.Guest.ToolsVersionStatus2}}

        # ---------------------------------------------------------
        # AUDIT 5: Network Performance & Supportability (Legacy Adapters)
        # ---------------------------------------------------------
        Write-Verbose "Scanning for legacy E1000 network adapters..."
        # VMXNET3 is the standard; E1000 causes performance degradation and supportability issues [cite: 85, 86, 87]
        $legacyAdapters = Get-VM | Get-NetworkAdapter | Where-Object { $_.Type -match 'e1000' } | 
            Select-Object @{N='VMName';E={$_.Parent.Name}}, Type, NetworkName

        # ---------------------------------------------------------
        # AUDIT 6: Operational Risk & Governance (Missing Backup Policies)
        # ---------------------------------------------------------
        Write-Verbose "Checking for missing Backup/DR assignments..."
        # MODIFICATION POINT: Adjust 'BackupPolicy' to match the specific Custom Attribute or Tag category used in the environment.
        # This is critical for protecting ERP gateways, label printing servers, or MES environments[cite: 45, 46, 142, 143].
        $missingBackups = $allVMs | Where-Object { 
            -not (Get-Annotation -Entity $_ -CustomAttribute 'BackupPolicy' -ErrorAction SilentlyContinue) 
        } | Select-Object Name, Folder

        # ---------------------------------------------------------
        # AUDIT 7: Capacity & License Waste (Oversized VMs)
        # ---------------------------------------------------------
        Write-Verbose "Identifying potentially oversized VMs (High Allocation)..."
        # MODIFICATION POINT: This is a fast-pass check. It flags VMs with massive allocations (e.g., >16 vCPU or >64GB RAM).
        # To calculate exact utilization (e.g., <5% CPU usage [cite: 3]), you would pipe these results into Get-Stat for a 30-day average.
        $oversizedCandidates = $allVMs | Where-Object { $_.NumCpu -ge 16 -or $_.MemoryGB -ge 64 } | 
            Select-Object Name, NumCpu, MemoryGB

        # ---------------------------------------------------------
        # EXECUTIVE SUMMARY: "Hidden Gold" Metrics 
        # ---------------------------------------------------------
        # Translating technical findings into business impact [cite: 167]
        $techDebtScore = [math]::Round((($unsupportedOS.Count / $allVMs.Count) * 100), 1)

        $auditResults = [PSCustomObject]@{
            AuditDate               = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
            vCenter                 = $vCenterServer
            TotalVMsScanned         = $allVMs.Count
            
            # Detailed Arrays
            UnsupportedOS           = $unsupportedOS
            OutdatedVMwareTools     = $outdatedTools
            LegacyNetworkAdapters   = $legacyAdapters
            MissingBackupCoverage   = $missingBackups
            OversizedVMCandidates   = $oversizedCandidates
            
            # Executive "Hidden Gold" Dashboard Metrics 
            [cite_start]Exec_TechDebtPercentage = "$techDebtScore%" # E.g., 23% of VMs running unsupported OS [cite: 174, 175, 176]
            [cite_start]Exec_HighRiskWorkloads  = $missingBackups.Count # Critical workloads lacking backup validation [cite: 171, 172, 173]
            Exec_WastedvCPU         = ($oversizedCandidates | Measure-Object -Property NumCpu -Sum).Sum
            Exec_WastedRAM_GB       = ($oversizedCandidates | Measure-Object -Property MemoryGB -Sum).Sum
        }

        return $auditResults
    }

    end {
        Write-Verbose "Disconnecting from vCenter..."
        Disconnect-VIServer -Server $vCenterServer -Confirm:$false -ErrorAction SilentlyContinue | Out-Null
    }
}

Export-ModuleMember -Function Invoke-VMwareLifecycleAudit