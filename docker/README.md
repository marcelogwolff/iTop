# Running iTop in containers

Requires Docker with the Compose plugin.

| Service | Content |
|---------|---------|
| `app`   | Apache, PHP 8.3 and iTop |
| `db`    | MariaDB 10.11, not published outside the Compose network |
| `cron`  | Background tasks (`webservices/cron.php`), optional profile |

## Installation

1. `cp docker/env.example .env`, then set `DB_PASSWORD`.
2. `docker compose up -d --build`
3. Open <http://localhost:8080> and follow the setup wizard. On the database page enter:
    - Server name: `db`
    - Login / password: `DB_USER` / `DB_PASSWORD` from `.env`
    - Database: use the existing one, `itop` (`DB_NAME`)
4. Set `ITOP_CRON_USER` and `ITOP_CRON_PASSWORD` in `.env` to an iTop administrator account, then start the background
   tasks: `docker compose --profile cron up -d`

## Daily use

- Logs: `docker compose logs -f app`; iTop logs: `docker compose exec app ls log`
- Extensions: copy them to `extensions/`, then run the setup again.
- Stop: `docker compose down`. Adding `-v` also **deletes the database and all iTop data**.

## Changing the code, or upgrading

The code is copied in the image, so rebuild it: `docker compose up -d --build`.
The compiled datamodel is kept in the `env` volume: after a change of version, datamodel or extensions, run the setup again.
The configuration file is read-only once iTop is installed, so unlock it first:

```
docker compose exec app chmod u+w conf/production/config-itop.php
```

then open <http://localhost:8080/setup/>. The setup makes the file read-only again.

## Production

Put an HTTPS reverse proxy in front of `app`, set `app_root_url` to the public URL in the iTop configuration, and
back up the `db`, `conf` and `data` volumes.
