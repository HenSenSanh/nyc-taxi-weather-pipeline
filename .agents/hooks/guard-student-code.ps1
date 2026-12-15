$ErrorActionPreference = 'Stop'

function Emit-Decision {
    param(
        [string]$Decision,
        [string]$Reason = ''
    )
    if ($Reason) {
        $obj = @{ decision = $Decision; reason = $Reason }
    } else {
        $obj = @{ decision = $Decision }
    }
    $obj | ConvertTo-Json -Compress
    exit 0
}

function Normalize-FullPath {
    param(
        [string]$RawPath,
        [string]$BaseDir
    )
    if ([string]::IsNullOrWhiteSpace($RawPath)) {
        return ''
    }
    $clean = $RawPath.Trim().Replace('/', '\')
    if (-not [System.IO.Path]::IsPathRooted($clean)) {
        $clean = Join-Path $BaseDir $clean
    }
    return [System.IO.Path]::GetFullPath($clean).TrimEnd('\').ToLowerInvariant()
}

try {
    $rawInput = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($rawInput)) {
        Emit-Decision -Decision 'deny' -Reason 'LEARNING MODE HARD GUARD: Empty hook payload; denying write by default.'
    }

    $payload = $rawInput | ConvertFrom-Json
    $repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
    $baseDir = if ($payload.cwd) { [string]$payload.cwd } else { $repoRoot }

    $targetPath = ''
    if ($payload.toolCall -and $payload.toolCall.args) {
        $argsObj = $payload.toolCall.args
        foreach ($propName in @('Path', 'path', 'TargetFile', 'targetFile', 'file_path', 'FilePath')) {
            $prop = $argsObj.PSObject.Properties | Where-Object { $_.Name -ieq $propName } | Select-Object -First 1
            if ($prop -and -not [string]::IsNullOrWhiteSpace([string]$prop.Value)) {
                $targetPath = [string]$prop.Value
                break
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($targetPath)) {
        Emit-Decision -Decision 'deny' -Reason 'LEARNING MODE HARD GUARD: Could not determine target file path; denying write.'
    }

    $normalizedTarget = Normalize-FullPath -RawPath $targetPath -BaseDir $baseDir
    $allowedProgress = Normalize-FullPath -RawPath (Join-Path $repoRoot 'PROGRESS.md') -BaseDir $repoRoot

    if ($normalizedTarget -eq $allowedProgress) {
        Emit-Decision -Decision 'allow'
    }

    if ($payload.artifactDirectoryPath) {
        $allowedArtifactDir = (Normalize-FullPath -RawPath ([string]$payload.artifactDirectoryPath) -BaseDir $baseDir) + '\'
        if ($normalizedTarget.StartsWith($allowedArtifactDir)) {
            Emit-Decision -Decision 'allow'
        }
    }

    Emit-Decision -Decision 'deny' -Reason "LEARNING MODE HARD GUARD: Agent is forbidden from modifying '$targetPath'. Only PROGRESS.md is writable by the mentor; student must write all code manually."
} catch {
    Emit-Decision -Decision 'deny' -Reason "LEARNING MODE HARD GUARD: Hook evaluation error ($($_.Exception.Message)); denying write."
}
