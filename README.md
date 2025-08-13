# Docker P4 Server

- Create `.env` to configure the server:

```shell
P4PORT=1666
# starts as super user on new servers, but this
# should represent a service user for running triggers,
# and different super users setup instead
P4USER=p4bot
P4PASSWD=password123

SERVER_ID=main
CASE_INSENSITIVE=1
```

- `P4PORT` will configure both the docker container and p4 server ports.
- Run `docker-compose up -d`
