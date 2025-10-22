FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

# Install system dependencies
RUN apt-get update \
    && apt-get -y --no-install-recommends install \
    wget ca-certificates rclone cron \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy Python project files
COPY pyproject.toml uv.lock ./
COPY preprocess_func/ ./preprocess_func/
COPY preprocess_all.py copy_files_to_s3.sh test-pipeline.sh cron-wrapper.sh ./

# Install Python dependencies
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --locked --no-install-project --no-dev

# Make the shell scripts executable
RUN chmod +x /app/copy_files_to_s3.sh /app/test-pipeline.sh /app/cron-wrapper.sh

# Copy and set up cron job
COPY preprocesscron /etc/cron.d/preprocessing-cron
RUN chmod 0644 /etc/cron.d/preprocessing-cron

# Create a startup script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENTRYPOINT ["docker-entrypoint.sh"]