cd ..
pwd
ls -al

docker run --rm \
  -v $(pwd)/sql:/flyway/sql \
  -v $(pwd)/cicd/flyway.conf:/flyway/conf/flyway.conf \
  flyway/flyway:11.3.0 \
  -url=$DB_URL \
  -password=$DB_PASSWORD \
  $FLYWAY_COMMAND