FROM python:3.14-slim

COPY --from=ghcr.io/astral-sh/uv:latest /uv /bin/uv

WORKDIR /app

# Use the base image's Python instead of downloading another Python inside Docker
ENV UV_PYTHON_PREFERENCE=only-system

# Install production dependencies only (skips notebook in [dependency-groups].dev)
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project

ENV PATH="/app/.venv/bin:$PATH"
ENV ARTIFACTS_DIR="/app/artifacts"

COPY main.py schemas.py fetch_artifacts.py entrypoint.sh ./
RUN chmod +x entrypoint.sh

EXPOSE 8000
ENTRYPOINT ["./entrypoint.sh"]

