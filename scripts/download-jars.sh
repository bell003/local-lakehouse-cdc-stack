#!/usr/bin/env bash
set -e
mkdir -p ./jars

HOST="repo1.maven.org"
ARTIFACTS=(
  "org/postgresql/postgresql/42.7.3/postgresql-42.7.3.jar"
  "com/amazonaws/aws-java-sdk-bundle/1.12.262/aws-java-sdk-bundle-1.12.262.jar"
  "org/apache/hadoop/hadoop-aws/3.3.4/hadoop-aws-3.3.4.jar"
  "org/apache/iceberg/iceberg-spark-runtime-3.5_2.12/1.10.1/iceberg-spark-runtime-3.5_2.12-1.10.1.jar"
  "org/projectnessie/nessie-integrations/nessie-spark-extensions-3.5_2.12/0.103.5/nessie-spark-extensions-3.5_2.12-0.103.5.jar"
  "org/apache/spark/spark-sql-kafka-0-10_2.12/3.5.0/spark-sql-kafka-0-10_2.12-3.5.0.jar"
  "org/apache/kafka/kafka-clients/3.4.1/kafka-clients-3.4.1.jar"
  "org/apache/spark/spark-token-provider-kafka-0-10_2.12/3.5.0/spark-token-provider-kafka-0-10_2.12-3.5.0.jar"
  "org/apache/commons/commons-pool2/2.11.1/commons-pool2-2.11.1.jar"
)

for path in "\${ARTIFACTS[@]}"; do
  file="./jars/(basename "path")"
  if [ ! -f "\$file" ]; then
    echo "Downloading (basename "path")..."
    curl -fL "https://\${HOST}/maven2/path" -o "file"
  else
    echo "Already exists: (basename "path")"
  fi
done
echo "All JARs ready in ./jars/"
