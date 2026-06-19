@{
    RootModule = 'VMwareLifecycleAuditor.psm1'
    ModuleVersion = '1.0.0'
    GUID = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author = 'S&T Systems Group'
    CompanyName = 'S&T Systems Group'
    Copyright = '(c) S&T Systems Group. All rights reserved.'
    Description = 'Enterprise auditing module for vSphere lifecycle management and cost optimization.'
    PowerShellVersion = '5.1'
    RequiredModules = @('VMware.PowerCLI')
    FunctionsToExport = @('Invoke-VMwareLifecycleAudit')
}