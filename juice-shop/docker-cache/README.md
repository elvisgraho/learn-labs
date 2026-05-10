# Docker Image Cache

Place cached Docker image archives in this directory to provision the lab without pulling vulnerable app images from Docker Hub.

Expected files:

- `juice-shop.latest.tar.gz`
- `owasp-vulnerableapp.latest.tar.gz`
- `webgoat.latest.tar.gz`

Create or refresh them from a machine with Docker and network access:

```bash
cd juice-shop
./cache-docker-images.sh
```

The provisioner loads these archives when present. If an archive is missing, it falls back to `docker pull` for that image.
