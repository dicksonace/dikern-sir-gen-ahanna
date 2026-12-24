# Hosting on DigitalOcean (Docker)

One droplet runs everything with Docker Compose (`docker-compose.yml` at the repo root):

| Service     | What it does                                                          |
|-------------|-----------------------------------------------------------------------|
| `jitsi-*`   | Live classes: Jitsi video server at meet.sirgenahanna.com (web, prosody, jicofo, jvb). Only API tokens can join; video uses UDP 10000 |
| `caddy`     | HTTPS for all domains; serves the admin site, landing site and APK    |
| `app`       | Laravel API (PHP-FPM 8.4)                                             |
| `queue`     | `php artisan queue:work`                                              |
| `scheduler` | `php artisan schedule:work`                                           |
| `mysql`     | MySQL 8.4                                                             |

Data that must survive rebuilds lives in Docker volumes: `mysql` (the database) and
`storage` (uploads: ID documents, payment slips, attachments, plus logs).

## 1. Create the droplet

- Ubuntu 24.04, Bangalore (BLR1), Premium Intel **4 GB RAM / 2 vCPU** ($32/mo). The settings are sized for this; see `backend/docker/www.conf` and the mysql `command` in `docker-compose.yml` to raise them after a resize, with your SSH key added.
- Turn on **droplet backups**.
- Install Docker: `curl -fsSL https://get.docker.com | sh`
- Add 2 GB of swap as a safety margin:
  `fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile && echo '/swapfile none swap sw 0 0' >> /etc/fstab`
- Make a deploy user:
  ```sh
  adduser --disabled-password --gecos "" deploy
  usermod -aG docker deploy
  mkdir -p /home/deploy/.ssh && cp ~/.ssh/authorized_keys /home/deploy/.ssh/
  chown -R deploy:deploy /home/deploy/.ssh
  mkdir -p /opt/sirgenahanna && chown deploy:deploy /opt/sirgenahanna
  ufw allow OpenSSH && ufw allow 80 && ufw allow 443 && ufw allow 10000/udp && ufw --force enable
  ```

## 2. Production settings

Run the deploy once (step 4). It stops and asks for `backend/.env`. Then, on the droplet:

```sh
cd /opt/sirgenahanna
cp backend/.env.production.example backend/.env
nano backend/.env      # fill DB_PASSWORD, DB_ROOT_PASSWORD, MAIL_PASSWORD
```

Use the **same `APP_KEY` as Hostinger**, or password-reset links, sessions
and encrypted values stop working. Copy it from `~/domains/sirgenahanna.com/api-backend/.env`.

## 3. Move the data from Hostinger

On Hostinger:
```sh
cd ~/domains/sirgenahanna.com/api-backend
mysqldump -u <user> -p <database> > ~/sirgen.sql
tar -czf ~/sirgen-storage.tgz -C storage app
```
Copy both files to the droplet (`scp`), then on the droplet:
```sh
cd /opt/sirgenahanna
docker compose exec -T mysql sh -c 'mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"' < ~/sirgen.sql
docker compose cp ~/sirgen-storage.tgz app:/tmp/s.tgz
docker compose exec -u root app sh -c 'tar -xzf /tmp/s.tgz -C storage && chown -R www-data:www-data storage && rm /tmp/s.tgz'
```

## 4. Deploy

From your Mac, in the repo:
```sh
DO_HOST=deploy@<droplet-ip> scripts/deploy-digitalocean.sh
```
It copies the code, rebuilds the images, runs migrations, restarts the workers and uploads
the APK if one is built.

## 5. Point the domains

DNS stays at Hostinger. In hPanel → Domains → sirgenahanna.com → DNS / Nameservers,
set these A records to the droplet IP (edit the existing ones, delete any AAAA or CNAME
for the same names):

| Type | Name    | Points to    | TTL |
|------|---------|--------------|-----|
| A    | `@`     | droplet IP   | 300 |
| A    | `www`   | droplet IP   | 300 |
| A    | `api`   | droplet IP   | 300 |
| A    | `admin` | droplet IP   | 300 |
| A    | `meet`  | droplet IP   | 300 |

Leave the MX, SPF/DKIM (TXT) and `mail` records alone: email stays on Hostinger, and the
app still sends through `smtp.hostinger.com`.

Caddy gets HTTPS certificates by itself once the names resolve to the droplet. Check with
`dig +short api.sirgenahanna.com`. Keep the Hostinger site in place until the droplet
checks out; switching back is just changing the A records again.

## Everyday commands (on the droplet, in /opt/sirgenahanna)

```sh
docker compose ps                         # what's running
docker compose logs -f app queue          # logs
docker compose exec app php artisan tinker
docker compose exec mysql sh -c 'mysqldump -u root -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"' > backup.sql
```

Droplet backups cover the volumes, but also keep a nightly `mysqldump` copied off the server.
