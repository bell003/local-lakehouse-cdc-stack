winget install --id Git.Git -e --source winget


git --version
cd C:\
git clone https://github.com
cd .\local-lakehouse-cdc-stack


-----------------------------
Configure your Git identity :
-----------------------------
git config --global user.name "bell003"
git config --global user.email "<your-github-email>"


$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
git --version


Test-Path "C:\Program Files\Git\cmd\git.exe"




cd C:\
git clone https://github.com
cd .\local-lakehouse-cdc-stack

git config --global user.name "bell003"
git config --global user.email "<your-github-email>"



New-Item -ItemType Directory -Force -Path ".\postgres-init", ".\scripts", ".\connectors", ".\spark-conf", ".\trino\catalog", ".\superset-conf", ".\jars", ".\work-dir" | Out-Null
New-Item -ItemType File -Force -Path ".\jars\.gitkeep", ".\work-dir\.gitkeep" | Out-Null

Copy-Item "C:\spark-local\compose.yaml" .\
Copy-Item "C:\spark-local\flipkart_ddl.sql" .\
Copy-Item "C:\spark-local\connectors\flipkart-pg.json" .\connectors\
Copy-Item "C:\spark-local\spark-conf\spark-defaults.conf" .\spark-conf\
Copy-Item "C:\spark-local\trino\catalog\*.properties" .\trino\catalog\
Copy-Item "C:\spark-local\superset-conf\superset_config.py" .\superset-conf\


docker compose -f C:\spark-local\compose.yaml --profile full down


--------------
# 1. Create .gitignore
@'
# Local secrets
.env

# Heavy JARs (downloaded via scripts/download-jars.ps1 or .sh)
jars/*.jar

# Scratch notebooks, logs, and local outputs
work-dir/*
!work-dir/.gitkeep

# Python & OS artifacts
__pycache__/
*.pyc
.ipynb_checkpoints/
.DS_Store
Thumbs.db
'@ | Set-Content -Path ".\.gitignore" -Encoding UTF8

# 2. Create .env.example
@'
# Copy this file to .env and update values before running docker compose

POSTGRES_DB=metastore
POSTGRES_USER=hive
POSTGRES_PASSWORD=hive

NESSIE_DB=nessie
NESSIE_USER=nessie
NESSIE_PASSWORD=nessie

MINIO_ROOT_USER=minio
MINIO_ROOT_PASSWORD=minio123

SUPERSET_SECRET_KEY=change_me_to_a_long_random_string
SUPERSET_ADMIN_USER=admin
SUPERSET_ADMIN_PASSWORD=admin
SUPERSET_ADMIN_EMAIL=admin@local.dev
'@ | Set-Content -Path ".\.env.example" -Encoding UTF8

# 3. Create postgres-init/init-db.sql (Auto-creates metadata & source DBs on first boot)
@'
CREATE DATABASE superset;
CREATE DATABASE airflow;
CREATE DATABASE flipkart;
'@ | Set-Content -Path ".\postgres-init\init-db.sql" -Encoding UTF8

# 4. Create scripts/download-jars.ps1
@'
New-Item -ItemType Directory -Force -Path ".\jars" | Out-Null

$jars = @(
    "https://maven.org",
    "https://maven.org",
    "https://maven.org",
    "https://maven.org",
    "https://maven.org",
    "https://maven.org",
    "https://maven.org",
    "https://maven.org",
    "https://maven.org"
)

foreach ($url in $jars) {
    $file = Split-Path $url -Leaf
    $dest = ".\jars\$file"
    if (-Not (Test-Path $dest)) {
        Write-Host "Downloading $file..."
        Invoke-WebRequest -Uri $url -OutFile $dest
    } else {
        Write-Host "Already exists: $file"
    }
}
Write-Host "All JARs ready in .\jars\" -ForegroundColor Green
'@ | Set-Content -Path ".\scripts\download-jars.ps1" -Encoding UTF8
---------------------------------------------

    volumes:
      - pgdata:/var/lib/postgresql/data
      - ./postgres-init/init-db.sql:/docker-entrypoint-initdb.d/01-init-db.sql:ro
--------------------------------------------

Copy-Item .\.env.example .\.env


.\scripts\download-jars.ps1


docker compose --profile full up -d


---------
@'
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
'@ | Set-Content -Path ".\scripts\download-jars.ps1" -Encoding UTF8


---------------

.\scripts\download-jars.ps1
Get-ChildItem .\jars\*.jar | Select-Object Name, Length


docker compose --profile full up -d
docker compose --profile full ps




# Load Flipkart OLTP schema into the auto-created flipkart database
Get-Content .\flipkart_ddl.sql | docker exec -i metastore-db psql -v ON_ERROR_STOP=1 -U hive -d flipkart

# Register the secret-free Debezium Postgres connector
Invoke-RestMethod -Uri "http://localhost:8083/connectors" -Method Post -ContentType "application/json" -InFile ".\connectors\flipkart-pg.json"


Invoke-RestMethod -Uri "http://localhost:8083/connectors/flipkart-pg-connector/status" | ConvertTo-Json -Depth 4


---------------
Other useful psql equivalents
List all databases: \l
List tables in all schemas: \dt *.*
List schemas: \dn
Describe a table (columns, types, indexes): \d table_name
Switch database: \c database_name
Quit psql: \q


docker exec -it metastore-db psql -U hive -d flipkart