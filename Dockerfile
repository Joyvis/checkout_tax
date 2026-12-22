# Development image, used by the dev container and for plain `docker run`.
# The Ruby version must match .ruby-version.
FROM ruby:4.0.10-slim-trixie

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git \
  && rm -rf /var/lib/apt/lists/*

ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=$USER_UID

RUN groupadd --gid "$USER_GID" "$USERNAME" \
  && useradd --uid "$USER_UID" --gid "$USER_GID" --create-home "$USERNAME" \
  && chown -R "$USERNAME:$USERNAME" /usr/local/bundle

USER $USERNAME
WORKDIR /app

COPY --chown=$USERNAME:$USERNAME Gemfile Gemfile.lock* checkout_tax.gemspec ./
COPY --chown=$USERNAME:$USERNAME lib/checkout_tax/version.rb lib/checkout_tax/
RUN bundle install

COPY --chown=$USERNAME:$USERNAME . .

CMD ["bundle", "exec", "rake"]
