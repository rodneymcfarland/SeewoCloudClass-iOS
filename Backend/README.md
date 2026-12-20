# 希沃云班后端

零依赖后端：Python 3.10+ 标准库 + SQLite，自带演示数据、令牌鉴权与全部资源接口，iOS 端已完整接入。

## 启动

```bash
# 方式一：直接运行（本机/服务器）
cd Backend
python3 server.py
# -> 希沃云班后端已启动: http://0.0.0.0:8080

# 方式二：Docker
docker compose up -d --build
```

验证：`curl http://127.0.0.1:8080/health` 返回 `{"status":"ok",...}`

## iOS 端连接

1. 先启动后端
2. App 登录后进入「我的 → 服务器设置」，打开「启用后端同步」
3. 地址：模拟器填 `http://127.0.0.1:8080`；真机填电脑/服务器的局域网或公网地址，如 `http://192.168.1.10:8080`（手机与电脑需同一 Wi-Fi）
4. 点「测试连接」确认成功，保存地址
5. 退出登录后重新登录 —— 将从后端拉取全部班级数据，之后的考勤、请假、通知、消息、相册、评价、值日、设备等增删改都会自动同步到后端；「立即同步」可手动拉取最新数据

## 接口一览

除 `/health`、`/auth/login` 外均需请求头 `Authorization: Bearer <token>`。

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/health` | 健康检查 |
| POST | `/auth/login` | `{name, role, phone, code}` → `{token, user}` |
| GET | `/class/bootstrap` | 一次拉取全部班级数据 |
| GET/POST | `/class/{resource}` | 列表 / 新建 |
| GET/PUT/DELETE | `/class/{resource}/{id}` | 详情 / 更新 / 删除 |
| POST | `/class/students/{id}/attendance` | 修改考勤 |
| POST | `/class/students/{id}/evaluate` | 评价加减分（自动生成评价记录） |
| POST | `/class/leaves/{id}/decision` | 请假审批（通过后学生考勤变「请假」） |
| POST | `/class/duties/{id}/toggle` | 值日完成切换 |
| POST | `/messages/conversations/{id}/messages` | 发送家校留言 |
| POST | `/messages/conversations/{id}/read` | 会话标为已读 |
| GET/PUT | `/class/settings` | 班训、通知开关 |

`resource` ∈ `students lessons notices leaves conversations album evaluations duties devices`，字段与 iOS `Models.swift` 完全一致（camelCase、UUID、ISO8601 日期）。

## 配置（环境变量）

| 变量 | 默认 | 说明 |
|---|---|---|
| `PORT` | `8080` | 监听端口 |
| `DB_PATH` | `./cloudclass.db` | SQLite 文件 |
| `TOKEN_SECRET` | 演示值 | 令牌签名密钥，**生产务必修改** |
| `LOGIN_CODE` | 空 | 设为具体值则登录验证码必须匹配；对接短信服务时在此校验 |

## 自测

```bash
python3 -m unittest discover -s Backend/tests -v   # 在工程根目录
```

覆盖：未登录拦截、登录、bootstrap 数据量、发布通知、请假审批联动考勤、删除。

## 上线建议

- 用 Nginx/Caddy 反代并启用 HTTPS，iOS 端地址改填 `https://你的域名`
- 修改 `TOKEN_SECRET`，验证码对接真实短信服务
- 数据量大时把 SQLite 换成 PostgreSQL（接口层无需改动）
