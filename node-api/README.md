# Node API Test

API test nhanh cho app `ERPAppMobile`.

## Cài đặt

```bash
cd node-api
npm install
```

## Chạy server

```bash
npm start
```

Server chạy tại `http://localhost:3000`.

Tài khoản test:
- `username`: `admin` (không phân biệt hoa thường)
- `password`: `123456`

## API

`POST /login`

Body JSON:

```json
{
    "username": "admin",
    "password": "123456"
}
```

Response:

```json
{
    "token": "jwt-token-here"
}
```
