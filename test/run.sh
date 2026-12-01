#!/usr/bin/env bash
# Apply every migration to a throwaway PostgreSQL, load the fixtures, and run
# each test/*.test.sql. Needs Docker; nothing else is installed or left behind.
set -euo pipefail

cd "$(dirname "$0")/.."
NAME="commerce-db-test-$$"
IMAGE="${POSTGRES_IMAGE:-postgres:16-alpine}"

docker run -d --rm --name "$NAME" -e POSTGRES_PASSWORD=test -e POSTGRES_DB=larkspan "$IMAGE" >/dev/null
trap 'docker rm -f "$NAME" >/dev/null 2>&1 || true' EXIT

# The image starts a temporary server for initdb, then restarts; wait for the real one.
for _ in $(seq 1 120); do
  if docker logs "$NAME" 2>&1 | grep -q 'PostgreSQL init process complete' &&
     docker exec "$NAME" pg_isready -U postgres -d larkspan -q; then
    break
  fi
  sleep 0.5
done

psql_file() {
  docker exec -i "$NAME" psql -U postgres -d larkspan -v ON_ERROR_STOP=1 -q -f - < "$1"
}

for f in $(ls db/migration/V*__*.sql | sort -V); do
  echo "migrate  $f"
  psql_file "$f"
done

psql_file test/fixtures.sql

for t in test/*.test.sql; do
  echo "test     $t"
  psql_file "$t"
done
echo "all tests passed"
