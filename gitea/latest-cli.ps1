# Find latest release of Gitea tea tool

# https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_preference_variables?view=powershell-7.4#verbosepreference
# $VerbosePreference = "Continue"
# $DebugPreference = "Continue"

$ErrorActionPreference = "Stop"

# https://dl.gitea.com/gitea-cli/2.1.0/gitea-cli-2.1.0-windows-amd64.exe.xz.sha256

$IndexURL = "https://dl.gitea.com/gitea-cli/latest/"
$branchRegex = "(?<version>\d+\.\d+(\.\d+)?)/"
$versionPattern = "(?<version>\d+\.\d+(\.\d+)?)"

$wanted = "/gitea-cli-" + $versionPattern + "-windows-amd64\.exe(\.(asc|sha256|asc\.sha256))?$"

$url = [System.Uri]$IndexURL

Write-Host "Reading $IndexURL"
$response = Invoke-HtmlRequest -Uri $IndexURL

$files = $response.links.href | ForEach-Object {
  if ($_ -match $branchRegex) {
    @{target = $_; version = [version]$Matches.version }
  }
} | Sort-Object -Descending -Property {
  $_.version
}, { $_ } | % { $_.target } | ForEach-Object {
  New-Object System.Uri -ArgumentList $url, $_
} | ForEach-Object -Begin { $found = $False } -Process {
  if (-not $found) {
    Write-Host "Reading $_"
    $folderURL = $_
    $folder = Invoke-HtmlRequest -Uri $_
    $folder.links.href | Where-Object {
      $_ -match $wanted
    } | ForEach-Object {
      $found = $True
      Write-Debug "accepted: ${folderURL} : $_"
      (New-Object System.Uri -ArgumentList $folderURL, $_).AbsoluteUri
    }
  }
}

if ($files) {
  $files[0] -match $versionPattern | Out-Null
  $version = $Matches.version -as [version]
} elseif ($Branch) {
  throw "no release found for ${Branch}"
} else {
  throw "no release found"
}

Write-Host "# last Version $version"

$files = $files | % {
  $u = [System.Uri]$_
  $name = $u.Segments[-1]
  "$_#cli-${version}/${name}"
}

Get-Url $files -ProjectName gitea-cli
