## Download & Extract Repository

Replace `YOUR_GITHUB_TOKEN` with a valid Personal Access Token (`Contents: Read-only`), then copy and paste the command for your operating system.

### Linux / macOS (Bash)
```bash
curl -fL -H "Authorization: Bearer YOUR_GITHUB_TOKEN" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" "https://github.com" -o repo.zip && unzip repo.zip && rm repo.zip
```





curl -fL -H "Authorization: Bearer github_ASDAFASDAF" "https://api.github.com/repos/ninjaflamingo-2025/repo-name/zipball" -o repo.zip && unzip repo.zip


$token = "github_pat_ASDADASDADADSDAF" 
$owner = "ninjaflamingo-2025"
$repo  = "mesh-network-registry"
$ref   = "main"

$headers = @{
    "Authorization"        = "Bearer $token"
    "Accept"               = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

$uri  = "https://api.github.com/repos/ninjaflamingo-2025/$repo/zipball"

Invoke-RestMethod -Uri $uri -Headers $headers -OutFile "$repo.zip"
Expand-Archive -Path "$repo.zip" -DestinationPath "./$repo" -Force




```powershell
$token = "github_pat_ASDADASDADADSDAF" 
$owner = "ninjaflamingo-2025"
$repo  = "mesh-network-registry"
$ref   = "main"

$headers = @{
    "Authorization"        = "Bearer $token"
    "Accept"               = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

$uri = "https://api.github.com/repos/$owner/$repo/zipball"

Invoke-RestMethod -Uri $uri -Headers $headers -OutFile "$repo.zip"
Expand-Archive -Path "$repo.zip" -DestinationPath "./$repo" -Force
```
