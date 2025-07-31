# Docker P4 Server

- Create `.env` to configure the server:

```shell
P4PORT=1666
P4USER=p4bot
P4PASSWD=p4botpass123

SERVER_ID=main
CASE_INSENSITIVE=1
```

- `P4PORT` will configure both the docker container and p4 server ports.
- Run `docker-compose up -d`
