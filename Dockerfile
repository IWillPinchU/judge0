ARG COMPILER_IMAGE=iwillpinchu/judge0-compilers-four:v2-cgroup@sha256:e947ebde942b3c5d0bf9db16dab9111fafecc597a8ed58df15f062345c561c18
FROM ${COMPILER_IMAGE} AS base

ENV JUDGE0_HOMEPAGE="https://github.com/IWillPinchU/judge0"
LABEL homepage=$JUDGE0_HOMEPAGE

ENV JUDGE0_SOURCE_CODE="https://github.com/IWillPinchU/judge0"
LABEL source_code=$JUDGE0_SOURCE_CODE

ENV JUDGE0_MAINTAINER="IWillPinchU"
LABEL maintainer=$JUDGE0_MAINTAINER

ENV JUDGE0_LEAN_MODE="true"

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      procps && \
    rm -rf /var/lib/apt/lists/*

EXPOSE 2358

WORKDIR /api

COPY Gemfile* ./
RUN bundle config set --local without 'development' && \
    bundle install --jobs=$(nproc)

COPY cron /etc/cron.d
RUN cat /etc/cron.d/* | crontab -

COPY . .

ENTRYPOINT ["/api/docker-entrypoint.sh"]
CMD ["/api/scripts/server"]

ENV JUDGE0_VERSION="1.2.0"
LABEL version=$JUDGE0_VERSION

FROM base AS development

RUN bundle config unset --local without && \
    bundle install --jobs=$(nproc) && \
    npm install -g --unsafe-perm aglio@2.3.0

CMD ["sleep", "infinity"]

FROM base AS production
