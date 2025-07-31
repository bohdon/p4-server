# Docker P4 Server

- Create `.env` with at least the following:

```
P4PORT=1666
P4USER=admin
P4PASSWD=p4dpass123
SERVER_ID=dev
```

- `P4PORT` will configure both the docker container and p4 server ports.
- Run `docker-compose up -d`
