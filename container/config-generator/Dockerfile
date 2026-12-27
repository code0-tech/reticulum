ARG RETICULUM_IMAGE_TAG=local
ARG RUBY_TAG=$RETICULUM_IMAGE_TAG

FROM ghcr.io/code0-tech/reticulum/ci-builds/ruby:$RUBY_TAG

ARG RETICULUM_IMAGE_TAG=local
LABEL org.opencontainers.image.version=$RETICULUM_IMAGE_TAG

WORKDIR /config-generator
COPY container/config-generator/templates templates
COPY container/config-generator/generate.rb generate.rb

CMD ["ruby", "generate.rb"]
