New-Item -ItemType Directory -Force -Path ".\jars" | Out-Null

$artifacts = @(
    @{ g = "org/postgresql"; a = "postgresql"; v = "42.7.3" },
    @{ g = "com/amazonaws"; a = "aws-java-sdk-bundle"; v = "1.12.262" },
    @{ g = "org/apache/hadoop"; a = "hadoop-aws"; v = "3.3.4" },
    @{ g = "org/apache/iceberg"; a = "iceberg-spark-runtime-3.5_2.12"; v = "1.10.1" },
    @{ g = "org/projectnessie/nessie-integrations"; a = "nessie-spark-extensions-3.5_2.12"; v = "0.103.5" },
    @{ g = "org/apache/spark"; a = "spark-sql-kafka-0-10_2.12"; v = "3.5.0" },
    @{ g = "org/apache/kafka"; a = "kafka-clients"; v = "3.4.1" },
    @{ g = "org/apache/spark"; a = "spark-token-provider-kafka-0-10_2.12"; v = "3.5.0" },
    @{ g = "org/apache/commons"; a = "commons-pool2"; v = "2.11.1" }
)

$hostName = "repo1.maven.org"
foreach ($item in $artifacts) {
    $file = "$($item.a)-$($item.v).jar"
    $dest = ".\jars\$file"
    $uri = "https://$hostName/maven2/$($item.g)/$($item.a)/$($item.v)/$file"
    if (-Not (Test-Path $dest)) {
        Write-Host "Downloading $file..."
        Invoke-WebRequest -Uri $uri -OutFile $dest
    } else {
        Write-Host "Already exists: $file"
    }
}
Write-Host "All JARs ready in .\jars\" -ForegroundColor Green
