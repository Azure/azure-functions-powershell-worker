# Copyright (c) Microsoft. All rights reserved.
# Licensed under the MIT license. See LICENSE file in the project root for full license information.

BeforeAll {
    $startE2E = Join-Path $TestDrive 'Start-E2ETest.ps1'
    Copy-Item (Join-Path $PSScriptRoot '../E2E/Start-E2ETest.ps1') $startE2E
}

Describe 'E2E Core Tools download' {
    BeforeEach {
        Mock Invoke-RestMethod { throw "Unexpected request to $Uri" }
        Mock Expand-Archive { throw 'Reached archive extraction' }
    }

    It 'downloads a versioned release directly and rejects a corrupt ZIP before extraction' {
        Mock Invoke-RestMethod { Set-Content -LiteralPath $OutFile -Value 'corrupt archive' } -ParameterFilter {
            $Uri -match '^https://github\.com/Azure/azure-functions-core-tools/releases/download/(\d+\.\d+\.\d+)/Azure\.Functions\.Cli\.[\w-]+\.\1\.zip$'
        }

        { & $startE2E } | Should -Throw '*SHA-256 mismatch*'

        Should -Invoke Invoke-RestMethod -Times 1 -Exactly
        Should -Invoke Expand-Archive -Times 0 -Exactly
        Join-Path $TestDrive 'Azure.Functions.Cli.zip' | Should -Not -Exist
    }

    It 'does not apply the release checksum to an integration build' {
        Mock Invoke-RestMethod { 'integration' } -ParameterFilter {
            $Uri -like 'https://functionsintegclibuilds.blob.core.windows.net/*/version.txt'
        }
        Mock Invoke-RestMethod { Set-Content -LiteralPath $OutFile -Value 'integration archive' } -ParameterFilter {
            $Uri -like 'https://functionsintegclibuilds.blob.core.windows.net/*.zip'
        }

        { & $startE2E -UseCoreToolsBuildFromIntegrationTests } | Should -Throw 'Reached archive extraction'
    }
}
