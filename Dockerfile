
# ============================================================
# STAGE 1: BUILD DEPENDENCIES
# ============================================================

# Use Python 3.13 because pyproject.toml requires >=3.13
FROM python:3.13-slim AS builder

# Copy uv package manager from its official image
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

# Set working directory
WORKDIR /app

# Configure uv
# Use the Python already installed in this image
# Do not download another Python version
# Install dependencies inside /app/.venv
ENV UV_PYTHON_DOWNLOADS=never \
    UV_PROJECT_ENVIRONMENT=/app/.venv \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy

# Copy dependency files
COPY pyproject.toml uv.lock ./

# Install dependencies using Python 3.13
RUN uv sync --python /usr/local/bin/python3.13 --frozen --no-install-project --no-dev


# ============================================================
# STAGE 2: RUNTIME
# ============================================================

# Use the SAME Python version as the builder
FROM python:3.13-slim

# Create a non-root user for security
RUN groupadd --system app && useradd --system --gid app --create-home app

# Set working directory
WORKDIR /app

# Copy virtual environment from builder
COPY --from=builder /app/.venv /app/.venv

# Add virtual environment binaries to PATH
ENV PATH="/app/.venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

# Copy application source code
COPY --chown=app:app app/ ./app/
COPY --chown=app:app alembic.ini ./alembic.ini ./
COPY --chown=app:app alembic/ ./alembic/

# Run application as a non-root user
USER app

# Expose application port
EXPOSE 8000

# Start FastAPI application using Uvicorn
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
