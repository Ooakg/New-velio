# Fixed HTTP Server for serving static files
$port = 8080
$url = "http://localhost:$port/"

Write-Host "Starting server at $url"
Write-Host "Press Ctrl+C to stop"

try {
    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add($url)
    $listener.Start()
    
    Write-Host "Server is running at $url"
    
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        $requestedFile = $request.Url.LocalPath
        if ($requestedFile -eq "/") {
            $requestedFile = "/index.html"
        }
        
        $filePath = Join-Path $PWD ($requestedFile.TrimStart('/'))
        
        if (Test-Path $filePath -PathType Leaf) {
            try {
                # Set content type first
                $extension = [System.IO.Path]::GetExtension($filePath).ToLower()
                switch ($extension) {
                    ".html" { $response.ContentType = "text/html; charset=utf-8" }
                    ".css" { $response.ContentType = "text/css" }
                    ".js" { $response.ContentType = "application/javascript" }
                    ".png" { $response.ContentType = "image/png" }
                    ".jpg" { $response.ContentType = "image/jpeg" }
                    ".jpeg" { $response.ContentType = "image/jpeg" }
                    ".gif" { $response.ContentType = "image/gif" }
                    ".svg" { $response.ContentType = "image/svg+xml" }
                    default { $response.ContentType = "text/plain" }
                }
                
                # Read file as bytes
                $fileBytes = [System.IO.File]::ReadAllBytes($filePath)
                
                # Set content length and write response
                $response.ContentLength64 = $fileBytes.Length
                $response.StatusCode = 200
                $response.OutputStream.Write($fileBytes, 0, $fileBytes.Length)
                
            } catch {
                Write-Host "Error serving file $filePath : $($_.Exception.Message)"
                $response.StatusCode = 500
                $errorMessage = "Internal Server Error"
                $errorBytes = [System.Text.Encoding]::UTF8.GetBytes($errorMessage)
                $response.ContentLength64 = $errorBytes.Length
                $response.ContentType = "text/plain"
                $response.OutputStream.Write($errorBytes, 0, $errorBytes.Length)
            }
        } else {
            $response.StatusCode = 404
            $notFoundMessage = "404 - File Not Found: $requestedFile"
            $notFoundBytes = [System.Text.Encoding]::UTF8.GetBytes($notFoundMessage)
            $response.ContentLength64 = $notFoundBytes.Length
            $response.ContentType = "text/plain"
            $response.OutputStream.Write($notFoundBytes, 0, $notFoundBytes.Length)
        }
        
        $response.OutputStream.Close()
    }
} catch {
    Write-Host "Error: $($_.Exception.Message)"
} finally {
    if ($listener) {
        $listener.Stop()
        Write-Host "Server stopped"
    }
}