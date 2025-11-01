# PENMAN

ACCESS DB

```bash
psql -h localhost -U appuser -d appdb -W
```

psql "postgresql://appuser:StrongP@ssw0rd@localhost:5432/appdb"

CREATE USER

```bash
curl -H "Content-Type: application/json" -d '{"name": "John", "email":"test@gmail.com"}' http://localhost:4000/api/users
```

GET USERS

```bash
curl  http://localhost:4000/api/users
```
