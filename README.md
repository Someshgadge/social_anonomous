# Anonymous Nearby Chat Application

## Overview

This repository contains a production-ready backend scaffold for an anonymous location-based chat application.

## Stack

- Mobile App: Flutter
- Backend API: FastAPI
- Authentication: JWT + Refresh Tokens + Guest Accounts
- Database: PostgreSQL + PostGIS
- Cache: Redis
- Real-time: FastAPI WebSockets
- Maps: OpenStreetMap + MapLibre
- Reverse Proxy: Nginx
- Storage: MinIO
- Push Notifications: Firebase Cloud Messaging
- Background Jobs: Celery + Redis
- ORM: SQLAlchemy + Alembic
- Containers: Docker + Docker Compose
- CI/CD: GitHub Actions
- Monitoring: Prometheus + Grafana
- Logging: Loki + Grafana
- Analytics: PostHog (self-hosted)

## Setup

1. Copy `.env.example` to `.env`.
2. Run `docker compose up --build`.
3. Visit `http://localhost:8000/docs` for API documentation.
