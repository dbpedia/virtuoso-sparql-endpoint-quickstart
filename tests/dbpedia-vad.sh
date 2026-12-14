#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Isolate the test from the user's database, data, and published ports.
workdir=$(mktemp -d)
export COMPOSE_PROJECT_NAME="vad-test-$$"
export COMPOSE_FILE="docker-compose.yml:$workdir/volumes.yml"
printf 'volumes:\n  testdb:\n' > "$workdir/volumes.yml"
export VIRTUOSO_DATABASE_DIR=testdb DATA_DIR="$workdir/data"
export VIRTUOSO_HTTP_PORT=127.0.0.1:0 VIRTUOSO_ISQL_PORT=0
export VIRTUOSO_ADMIN_PASSWD="test-$RANDOM-$$"
export DOMAIN=http://dbpedia.org DBP_LANG=en DBP_CATEGORY=Category
trap 'docker compose down --volumes --rmi local; rm -rf "$workdir"' EXIT

mkdir "$DATA_DIR"
echo '<http://dbpedia.org/resource/Berlin> <http://www.w3.org/2000/01/rdf-schema#label> "Berlin VAD test"@en .' > "$DATA_DIR/berlin.nt"

# The 7.2.13 base image reproduces #33 because it lacks dbpedia_dav.vad.
docker compose build --build-arg VIRTUOSO_TAG=7.2.13 store
docker compose up -d --no-build store
docker compose run --rm --build quickstart
curl -fsS --max-time 15 "http://$(docker compose port store 8890)/page/Berlin" > "$workdir/page.html"
if ! grep -Fq 'Berlin VAD test' "$workdir/page.html"; then
  echo "Expected /page/Berlin to display the imported label" >&2
  exit 1
fi

# A failed VAD install must stop the loader, even if a prior install succeeded.
docker compose exec -T --user root store rm /opt/virtuoso-opensource/vad/dbpedia_dav.vad
if docker compose run --rm quickstart > "$workdir/failure.log" 2>&1 ||
   ! grep -Fq '42VAD' "$workdir/failure.log" ||
   grep -Fq 'Starting load process' "$workdir/failure.log"; then
  cat "$workdir/failure.log" >&2
  echo "Expected a missing VAD to stop the loader before RDF import" >&2
  exit 1
fi
echo "DBpedia VAD checks passed"
