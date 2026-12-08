curl -fL -H "Authorization: Bearer github_ASDAFASDAF" "https://api.github.com/repos/ninjaflamingo-2025/repo-name/zipball" -o repo.zip && unzip repo.zip


$token = "github_ASDAFASDAF"
$owner = "ninjaflamingo-2025"
$repo  = "repo-name"
$ref   = "main" # Optional: omit '/$ref' to download the default branch

$headers = @{
    "Authorization"        = "Bearer $token"
    "Accept"               = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

# Use -OutFile to save the binary zip stream directly to disk
Invoke-RestMethod -Uri "https://api.github.com" `
                  -Headers $headers `
                  -OutFile "$repo.zip"
