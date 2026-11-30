# Stage 1: Build Stage
FROM debian:bookworm-slim AS build-env

ARG BASE_HREF=/

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*

# Install pinned stable Flutter SDK
RUN git clone --depth 1 -b stable https://github.com/flutter/flutter.git /usr/local/flutter
ENV PATH="/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin:${PATH}"

# Pre-cache web artifacts
RUN flutter config --enable-web && flutter precache --web

# Set working directory
WORKDIR /app

# Copy pubspec first for layer caching, then fetch packages
COPY pubspec.* ./
RUN flutter pub get

# Copy the rest of the project files
COPY . .

# Build release web bundle (override BASE_HREF for subpath hosting)
RUN flutter build web --release --base-href "${BASE_HREF}"

# Stage 2: Production Stage
FROM nginx:alpine

# Copy the Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy the build output from the build stage
COPY --from=build-env /app/build/web /usr/share/nginx/html

# Expose port 80
EXPOSE 80

# Start Nginx
CMD ["nginx", "-g", "daemon off;"]
