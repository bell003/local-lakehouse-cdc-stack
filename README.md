# Local Open-Source Data Lakehouse & CDC Streaming Stack

A self-contained, Docker Compose data engineering environment running entirely on a local machine without cloud subscriptions. It combines **log-based Change Data Capture (CDC)**, **event streaming**, **distributed lakehouse storage**, **federated SQL querying**, **orchestration**, and **BI dashboards**.

---

## Architecture Overview

```text
┌───────────────────┐     WAL (pgoutput)      ┌──────────────────────
  PostgreSQL 15        Debezium Connect     
  (OLTP Source &                              (CDC Worker :8083)   
   Metastore DB)                            ─────┬───────────┘
└───────────────────┘                                     │ JSON Events
                                                          ▼
                         
  Kafbat Kafka UI      Apache Kafka 3.7     
  (:8086)               Inspect & Monitor     (KRaft Mode :9092)   
                         
                                                           ReadStream
                                                          
     Read / Write        
  MinIO (S3)           Apache Spark 3.5     
  (:9000 / :9001)                             Master/Worker/Jupyter
                         
                                                         
           Iceberg Data/Metadata                          Catalog API
                                                         
                         
  Trino 441            Project Nessie       
  Query Engine          Git-like Catalog      (:19120 + Postgres)  
  (:8085)                                   

           SQLAlchemy
          
                         
  Apache Superset                             Apache Airflow 2.8   
  BI & SQL Lab                                Orchestration        
  (:8089)                                     (:8088)              
                         
```

---

## Service Directory & Ports

| Service | Container Name | Local URL / Port | Profile(s) | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **PostgreSQL 15** | `metastore-db` | `localhost:5432` | *default* | OLTP source DB (`flipkart`) & metadata store (`superset`, `airflow`) |
| **MinIO** | `minio` | `http://localhost:9001` (API: `9000`) | *default* | S3-compatible object storage for Apache Iceberg |
| **Project Nessie** | `nessie` | `http://localhost:19120` | *default* | Git-like catalog for Apache Iceberg tables |
| **Spark Master** | `spark-master` | `http://localhost:8080` (`7077`) | *default* | Distributed Spark 3.5 cluster manager |
| **Spark Worker** | `spark-worker` | `http://localhost:8081` | *default* | Spark executor node (4 GB RAM / 2 Cores) |
| **Jupyter Lab** | `jupyter` | `http://localhost:8888` | *default* | PySpark interactive notebooks (token disabled locally) |
| **Trino** | `trino` | `http://localhost:8085` | *default* | Distributed SQL query engine over Iceberg/Nessie |
| **Apache Kafka** | `kafka` | `localhost:9092` | `full`, `streaming` | Single-node KRaft event broker (no ZooKeeper) |
| **Debezium Connect** | `debezium` | `http://localhost:8083` | `full`, `streaming` | Postgres logical replication (`pgoutput`) CDC connector |
| **Kafka UI (Kafbat)** | `kafka-ui` | `http://localhost:8086` | `full`, `streaming` | Web UI for Kafka topics, consumer lag & Debezium connectors |
| **Apache Airflow** | `airflow` | `http://localhost:8088` | `full`, `orchestration` | Workflow orchestration (`LocalExecutor`) |
| **Apache Superset** | `superset` | `http://localhost:8089` | `full`, `superset` | SQL Lab & interactive BI dashboards |
| **Spark History** | `spark-history` | `http://localhost:18080` | `full`, `monitoring` | Completed Spark job event logs |

---

## First-Time Laptop Setup (Cold Start)

### 1. System Prerequisites
* **Docker Desktop** with Docker Compose v2+
* **RAM Allocation:** Allocate at least **1216 GB RAM** to Docker Desktop (`Settings  Resources  Memory`) when running `--profile full` to prevent OOM restarts (`Exit Code 137`).
* **Ports:** Ensure ports `5432`, `7077`, `80808081`, `8083`, `80858086`, `80888089`, `8888`, `90009001`, `9092`, `18080`, and `19120` are free on your host.

### 2. Pre-Start Configuration
1. **Create your `.env` file from the template:**
   ```powershell
   Copy-Item .env.example .env
   ```
   *(Update credentials in `.env` as needed. Generate a strong `SUPERSET_SECRET_KEY` via `[Convert]::ToBase64String((1..32 | ForEach-Object { Get-Random -Maximum 256 }))`.)*

2. **Download required Spark, Iceberg, Nessie & Kafka JARs into `./jars/`:**
   * **Windows (PowerShell):**
     ```powershell
     .\scripts\download-jars.ps1
     ```
   * **macOS / Linux:**
     ```bash
     chmod +x ./scripts/download-jars.sh && ./scripts/download-jars.sh
     ```

### 3. Boot the Stack
* **Start all services (`full` profile):**
  ```powershell
  docker compose --profile full up -d
  ```
* **Or start modularly by profile:**
  ```powershell
  docker compose up -d                      # Core lakehouse (Postgres, MinIO, Nessie, Spark, Jupyter, Trino)
  docker compose --profile streaming up -d  # Add Kafka, Debezium & Kafka UI
  docker compose --profile superset up -d   # Add Superset
  ```

*(First-boot note: Wait ~6090 seconds after startup for `trino` and `superset` to finish initializing until `docker compose --profile full ps` reports them as `(healthy)`.)*

### 4. Post-Boot Service Initialization (One-Time)
1. **MinIO (`http://localhost:9001`):** Log in with `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD` from `.env` and create a bucket named **`warehouse`** (required before creating Iceberg tables in Spark or Trino).
2. **PostgreSQL (`flipkart` OLTP Schema):** Load the sample e-commerce tables into the auto-created `flipkart` database:
   ```powershell
   Get-Content .\flipkart_ddl.sql | docker exec -i metastore-db psql -v ON_ERROR_STOP=1 -U hive -d flipkart
   ```
3. **Debezium CDC Connector (`http://localhost:8083`):** Register the Postgres CDC stream (credentials resolve dynamically via `EnvVarConfigProvider`):
   ```powershell
   Invoke-RestMethod -Uri "http://localhost:8083/connectors" -Method Post -ContentType "application/json" -InFile ".\connectors\flipkart-pg.json"
   ```
   Verify both connector and task are `RUNNING`:
   ```powershell
   Invoke-RestMethod -Uri "http://localhost:8083/connectors/flipkart-pg-connector/status" | ConvertTo-Json -Depth 4
   ```
4. **Airflow (`http://localhost:8088`):** Retrieve the auto-generated first-boot `admin` password:
   ```powershell
   docker exec airflow cat /opt/airflow/standalone_admin_password.txt
   ```

---

## Connecting Superset to Trino
1. Open Superset at `http://localhost:8089` and sign in using `SUPERSET_ADMIN_USER` / `SUPERSET_ADMIN_PASSWORD` from `.env`.
2. Navigate to **Settings (+)  Data  Connect database  Trino**.
3. Use the internal Docker network SQLAlchemy URI:
   ```text
   trino://admin@trino:8080/iceberg
   ```

---

## Useful Operations

* **Check Postgres WAL retention (CDC health):**
  ```powershell
  echo "SELECT slot_name, active, pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn)) AS retained_wal FROM pg_replication_slots;" | docker exec -i metastore-db psql -U hive -d flipkart
  ```
* **Stop all services (preserving persistent volumes):**
  ```powershell
  docker compose --profile full down
  ```
