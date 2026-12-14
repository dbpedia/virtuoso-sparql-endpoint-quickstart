ARG VIRTUOSO_TAG=latest

FROM debian:bookworm-slim AS dbpedia-vad
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates git python-is-python3

# OpenLink's build.sh uses the Git history and origin/master to set the VAD version.
ARG DBPEDIA_VAD_COMMIT=8a9c5991ff324c481b3db70139768aa9f9faf483
WORKDIR /dbpedia-vad
RUN git clone https://github.com/openlink/dbpedia-vad.git . && \
    git checkout --detach "$DBPEDIA_VAD_COMMIT" && \
    ./build.sh && \
    test -s dbpedia_dav.vad

FROM openlink/virtuoso-opensource-7:${VIRTUOSO_TAG}
COPY --from=dbpedia-vad /dbpedia-vad/dbpedia_dav.vad /opt/virtuoso-opensource/vad/dbpedia_dav.vad
