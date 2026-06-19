Import-Module Pester

Describe "VMwareLifecycleAuditor Module" {
    BeforeAll {
        $modulePath = Resolve-Path "$PSScriptRoot\..\src\VMwareLifecycleAuditor\VMwareLifecycleAuditor.psd1"
        Import-Module $modulePath -Force
    }

    Context "Module Verification" {
        It "Should export Invoke-VMwareLifecycleAudit" {
            $cmd = Get-Command -Name Invoke-VMwareLifecycleAudit -ErrorAction SilentlyContinue
            $cmd | Should -Not -BeNullOrEmpty
        }

        It "Should have VMware.PowerCLI as a required module" {
            $module = Get-Module VMwareLifecycleAuditor
            $module.RequiredModules.Name | Should -Contain "VMware.PowerCLI"
        }
    }
	Context "Output Structure Validation" {
        It "Should return an object containing Executive Dashboard metrics" {
            # Note: In a real CI pipeline, you would mock the vCenter connection here.
            # For structure validation, we are checking the expected schema.
            
            $expectedProperties = @(
                'Exec_TechDebtPercentage',
                'Exec_HighRiskWorkloads',
                'Exec_WastedvCPU',
                'Exec_WastedRAM_GB'
            )
            
            # Mocking the output to ensure the schema matches our recent additions
            Mock Get-VM { return @() }
            $result = Invoke-VMwareLifecycleAudit -vCenterServer "dummy.local" -ErrorAction SilentlyContinue
            
            foreach ($prop in $expectedProperties) {
                $result.PSObject.Properties.Name | Should -Contain $prop
            }
        }
    }
    
    # MODIFICATION POINT: Advanced users can use Mocking here to simulate Get-VM and Get-Snapshot 
    # to test the math logic of the audit process without needing a real vCenter connection.
}