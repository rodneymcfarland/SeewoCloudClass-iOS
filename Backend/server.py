#!/usr/bin/env python3
"""
希沃云班后端服务 —— 零依赖（Python 3.10+ 标准库 + SQLite）

运行:  python3 server.py            # 默认 http://0.0.0.0:8080
环境变量:
  PORT          监听端口（默认 8080）
  DB_PATH       SQLite 文件路径（默认 ./cloudclass.db）
  TOKEN_SECRET  登录令牌签名密钥（生产环境务必修改）
  LOGIN_CODE    演示验证码，任意 4 位以上默认通过；设为具体值则必须匹配

接口（除 /health、/auth/login 外均需 Authorization: Bearer <token>）:
  GET    /health
  POST   /auth/login                       {name, role, phone, code} -> {token, user}
  GET    /class/bootstrap                  一次拉取全部班级数据
  GET    /class/{resource}                 列表
  POST   /class/{resource}                 新建（body 为完整对象，含 id）
  PUT    /class/{resource}/{id}            更新/覆盖（不存在则创建）
  DELETE /class/{resource}/{id}            删除
  resource ∈ students|lessons|notices|leaves|conversations|album|evaluations|duties|devices
  POST   /class/students/{id}/attendance   {status, checkInTime}
  POST   /class/students/{id}/evaluate     {delta, reason, teacher}
  POST   /class/leaves/{id}/decision       {approved: bool}
  POST   /class/duties/{id}/toggle
  POST   /messages/conversations/{id}/messages  {sender, text}
  POST   /messages/conversations/{id}/read
  GET|PUT /class/settings                  {classMotto, notificationsEnabled}
"""
import base64
import hashlib
import hmac
import json
import os
import re
import sqlite3
import threading
import time
import uuid
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

PORT = int(os.environ.get("PORT", "8080"))
DB_PATH = os.environ.get("DB_PATH", os.path.join(os.path.dirname(os.path.abspath(__file__)), "cloudclass.db"))
SECRET = os.environ.get("TOKEN_SECRET", "change-me-in-production").encode()
LOGIN_CODE = os.environ.get("LOGIN_CODE", "")
RESOURCES = ["students", "lessons", "notices", "leaves", "conversations",
             "album", "evaluations", "duties", "devices"]
_lock = threading.Lock()


def now_iso(offset_seconds=0):
    dt = datetime.now(timezone.utc) + timedelta(seconds=offset_seconds)
    return dt.strftime("%Y-%m-%dT%H:%M:%SZ")


def uid():
    return str(uuid.uuid4()).upper()


# ---------------------------------------------------------------- storage
def db():
    conn = sqlite3.connect(DB_PATH)
    conn.execute("CREATE TABLE IF NOT EXISTS resources "
                 "(type TEXT, id TEXT, json TEXT, updated REAL, PRIMARY KEY(type,id))")
    conn.execute("CREATE TABLE IF NOT EXISTS kv (key TEXT PRIMARY KEY, value TEXT)")
    return conn


def list_resource(rtype):
    with _lock, db() as c:
        rows = c.execute("SELECT json FROM resources WHERE type=? ORDER BY updated", (rtype,)).fetchall()
    return [json.loads(r[0]) for r in rows]


def get_resource(rtype, rid):
    with _lock, db() as c:
        row = c.execute("SELECT json FROM resources WHERE type=? AND id=?", (rtype, rid)).fetchone()
    return json.loads(row[0]) if row else None


def upsert_resource(rtype, obj):
    obj.setdefault("id", uid())
    with _lock, db() as c:
        c.execute("INSERT INTO resources(type,id,json,updated) VALUES(?,?,?,?) "
                  "ON CONFLICT(type,id) DO UPDATE SET json=excluded.json, updated=excluded.updated",
                  (rtype, obj["id"], json.dumps(obj, ensure_ascii=False), time.time()))
    return obj


def delete_resource(rtype, rid):
    with _lock, db() as c:
        cur = c.execute("DELETE FROM resources WHERE type=? AND id=?", (rtype, rid))
    return cur.rowcount > 0


def get_settings():
    with _lock, db() as c:
        row = c.execute("SELECT value FROM kv WHERE key='settings'").fetchone()
    return json.loads(row[0]) if row else {"classMotto": "向阳而生，逐光而行", "notificationsEnabled": True}


def put_settings(s):
    with _lock, db() as c:
        c.execute("INSERT INTO kv(key,value) VALUES('settings',?) "
                  "ON CONFLICT(key) DO UPDATE SET value=excluded.value",
                  (json.dumps(s, ensure_ascii=False),))
    return s


# ---------------------------------------------------------------- auth
def make_token(user):
    payload = {"sub": user["id"], "name": user["name"], "role": user["role"],
               "exp": int(time.time()) + 30 * 24 * 3600}
    body = base64.urlsafe_b64encode(json.dumps(payload).encode()).decode().rstrip("=")
    sig = hmac.new(SECRET, body.encode(), hashlib.sha256).hexdigest()
    return f"{body}.{sig}"


def verify_token(token):
    try:
        body, sig = token.split(".", 1)
        expect = hmac.new(SECRET, body.encode(), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(sig, expect):
            return None
        payload = json.loads(base64.urlsafe_b64decode(body + "=" * (-len(body) % 4)))
        return payload if payload["exp"] > time.time() else None
    except Exception:
        return None


# ---------------------------------------------------------------- seed
def seed_if_empty():
    if list_resource("students"):
        return
    names = ["王小明", "李小红", "张子涵", "刘一诺", "陈思远", "杨雨桐", "周子墨", "吴佳怡",
             "郑浩然", "孙诗涵", "胡天宇", "朱可馨", "郭子睿", "何欣怡", "罗俊杰", "梁雅婷"]
    goals = ["数学口算全对", "每天读课外书20分钟", "字写得更工整", "跳绳一分钟150个",
             "背完本周古诗", "上课积极举手", "英语单词打卡21天", "帮助同学一次"]
    for i, name in enumerate(names):
        upsert_resource("students", {
            "id": uid(), "name": name, "number": i + 1, "gender": "男" if i % 2 == 0 else "女",
            "guardian": name[0] + "家长", "guardianPhone": f"138****{1000 + i * 37}",
            "points": 96 - i * 3, "goal": goals[i % len(goals)],
            "attendance": "请假" if i == 13 else ("迟到" if i == 4 else "已到"),
            "checkInTime": None if i == 13 else f"07:{40 + i % 18}"})
    subjects = [("语文", "李老师"), ("数学", "王老师"), ("英语", "Miss Chen"), ("科学", "赵老师"),
                ("体育", "刘老师"), ("美术", "周老师"), ("音乐", "吴老师"), ("道德与法治", "李老师")]
    times = [("08:00", "08:40"), ("08:50", "09:30"), ("09:50", "10:30"),
             ("10:40", "11:20"), ("14:00", "14:40"), ("14:50", "15:30")]
    for day in range(1, 6):
        for period in range(1, 7):
            sub, teacher = subjects[(day + period) % len(subjects)]
            upsert_resource("lessons", {"id": uid(), "weekday": day, "period": period,
                                        "subject": sub, "teacher": teacher,
                                        "room": "操场" if sub == "体育" else "三（2）班教室",
                                        "start": times[period - 1][0], "end": times[period - 1][1]})
    for n in [
        {"title": "本周五家长开放日", "body": "欢迎家长走进课堂，观摩语文、数学两节课，请提前在云班留言报名，入校请带身份证件。",
         "author": "李老师", "date": now_iso(), "isPinned": True, "isFullscreenPoster": True, "category": "通知"},
        {"title": "每日一诗 · 《望庐山瀑布》", "body": "日照香炉生紫烟，遥看瀑布挂前川。飞流直下三千尺，疑是银河落九天。",
         "author": "李老师", "date": now_iso(-86400), "isPinned": False, "isFullscreenPoster": False, "category": "海报"},
        {"title": "运动会报名开始", "body": "校运会下月举行，每人限报两项，请在周三前告诉体育委员。",
         "author": "刘老师", "date": now_iso(-172800), "isPinned": False, "isFullscreenPoster": False, "category": "活动"}]:
        upsert_resource("notices", {"id": uid(), **n})
    upsert_resource("leaves", {"id": uid(), "studentName": "何欣怡", "type": "病假",
                               "reason": "发烧就医，医生建议休息一天", "start": now_iso(),
                               "end": now_iso(86400), "applicant": "何欣怡妈妈",
                               "status": "待审批", "createdAt": now_iso(-3600)})
    upsert_resource("conversations", {"id": uid(), "title": "王小明家长", "subtitle": "家校留言",
                                      "symbol": "person.2.fill", "unread": 1, "messages": [
        {"id": uid(), "sender": "王小明家长", "text": "老师，小明今天的数学作业完成了吗？", "date": now_iso(-7200), "isMine": False},
        {"id": uid(), "sender": "李老师", "text": "完成了，口算全对，进步很大！", "date": now_iso(-7000), "isMine": True}]})
    upsert_resource("conversations", {"id": uid(), "title": "三（2）班家长群", "subtitle": "班级群聊",
                                      "symbol": "person.3.fill", "unread": 3, "messages": [
        {"id": uid(), "sender": "李老师", "text": "明天下午班会，请孩子们带一本喜欢的书分享。", "date": now_iso(-10800), "isMine": True}]})
    for title, cap, sym, hue in [("科学实验课", "观察植物的生长", "leaf.fill", 0.36),
                                 ("班级运动会", "接力赛冠军！", "figure.run", 0.07),
                                 ("优秀作业展", "本周优秀作业墙", "doc.text.fill", 0.58),
                                 ("美术作品", "我眼中的春天", "paintpalette.fill", 0.85)]:
        upsert_resource("album", {"id": uid(), "title": title, "caption": cap, "date": now_iso(),
                                  "symbol": sym, "hue": hue, "imageData": None})
    upsert_resource("evaluations", {"id": uid(), "studentName": "王小明", "delta": 2,
                                    "reason": "口算全对", "teacher": "王老师", "date": now_iso(-3600)})
    for i, day in enumerate(range(1, 6)):
        upsert_resource("duties", {"id": uid(), "weekday": day,
                                   "students": [names[i * 3 % 16], names[(i * 3 + 1) % 16], names[(i * 3 + 2) % 16]],
                                   "task": "擦黑板、扫地、整理图书角", "done": False})
    upsert_resource("devices", {"id": uid(), "name": "三（2）班云班牌", "location": "教学楼 3F 教室门口",
                                "isOnline": True, "isPoweredOn": True, "posterMode": False,
                                "volume": 0.6, "brightness": 0.8, "firmware": "v3.2.1"})
    upsert_resource("devices", {"id": uid(), "name": "三（2）班智慧黑板", "location": "教学楼 3F 教室内",
                                "isOnline": True, "isPoweredOn": True, "posterMode": False,
                                "volume": 0.5, "brightness": 0.9, "firmware": "v5.0.4"})
    put_settings({"classMotto": "向阳而生，逐光而行", "notificationsEnabled": True})
    print("[seed] demo data inserted")


# ---------------------------------------------------------------- http
class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        print(f"{self.command} {self.path} -> {args[1] if len(args) > 1 else ''}")

    def send_json(self, code, obj):
        data = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.send_header("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS")
        self.end_headers()
        self.wfile.write(data)

    def body_json(self):
        length = int(self.headers.get("Content-Length") or 0)
        if not length:
            return {}
        try:
            return json.loads(self.rfile.read(length).decode())
        except Exception:
            return {}

    def authed(self):
        auth = self.headers.get("Authorization", "")
        return verify_token(auth[7:]) if auth.startswith("Bearer ") else None

    def do_OPTIONS(self):
        self.send_json(204, {})

    def do_GET(self):
        self.route("GET")

    def do_POST(self):
        self.route("POST")

    def do_PUT(self):
        self.route("PUT")

    def do_DELETE(self):
        self.route("DELETE")

    def route(self, method):
        path = urlparse(self.path).path.rstrip("/") or "/"
        if path == "/health":
            return self.send_json(200, {"status": "ok", "service": "seewo-cloud-class",
                                        "time": now_iso()})
        if path == "/auth/login" and method == "POST":
            return self.login()
        if not self.authed():
            return self.send_json(401, {"error": "unauthorized", "message": "请先登录"})

        if path == "/class/bootstrap" and method == "GET":
            data = {r: list_resource(r) for r in RESOURCES}
            data.update(get_settings())
            return self.send_json(200, data)
        if path == "/class/settings":
            if method == "GET":
                return self.send_json(200, get_settings())
            if method == "PUT":
                return self.send_json(200, put_settings(self.body_json()))

        m = re.fullmatch(r"/class/(\w+)(?:/([\w-]+))?(?:/(\w+))?", path)
        if m and m.group(1) in RESOURCES:
            return self.resource(method, m.group(1), m.group(2), m.group(3))
        m = re.fullmatch(r"/messages/conversations/([\w-]+)/(messages|read)", path)
        if m and method == "POST":
            return self.conversation_action(m.group(1), m.group(2))
        return self.send_json(404, {"error": "not_found", "path": path})

    def login(self):
        b = self.body_json()
        phone, code = str(b.get("phone", "")), str(b.get("code", ""))
        role = b.get("role") if b.get("role") in ("教师", "家长", "学生") else "教师"
        if len(phone) < 11:
            return self.send_json(400, {"error": "bad_phone", "message": "请输入 11 位手机号"})
        if (LOGIN_CODE and code != LOGIN_CODE) or (not LOGIN_CODE and len(code) < 4):
            return self.send_json(400, {"error": "bad_code", "message": "验证码不正确"})
        defaults = {"教师": "李老师", "家长": "王小明家长", "学生": "王小明"}
        user = {"id": uid(), "name": b.get("name") or defaults[role], "role": role,
                "phone": phone, "school": "阳光实验小学", "className": "三年级（2）班",
                "avatarSymbol": "person.crop.circle.fill"}
        return self.send_json(200, {"token": make_token(user), "user": user})

    def resource(self, method, rtype, rid, action):
        if action:  # sub-actions
            obj = get_resource(rtype, rid)
            if not obj:
                return self.send_json(404, {"error": "not_found"})
            b = self.body_json()
            if rtype == "students" and action == "attendance":
                obj["attendance"] = b.get("status", obj["attendance"])
                obj["checkInTime"] = b.get("checkInTime")
            elif rtype == "students" and action == "evaluate":
                delta = int(b.get("delta", 0))
                obj["points"] = max(0, obj.get("points", 0) + delta)
                upsert_resource("evaluations", {"id": uid(), "studentName": obj["name"],
                                                "delta": delta, "reason": b.get("reason", ""),
                                                "teacher": b.get("teacher", "老师"), "date": now_iso()})
            elif rtype == "leaves" and action == "decision":
                obj["status"] = "已通过" if b.get("approved") else "已驳回"
                if b.get("approved"):
                    for s in list_resource("students"):
                        if s["name"] == obj["studentName"]:
                            s["attendance"] = "请假"
                            upsert_resource("students", s)
            elif rtype == "duties" and action == "toggle":
                obj["done"] = not obj.get("done", False)
            else:
                return self.send_json(404, {"error": "unknown_action", "action": action})
            return self.send_json(200, upsert_resource(rtype, obj))

        if method == "GET" and not rid:
            return self.send_json(200, list_resource(rtype))
        if method == "GET" and rid:
            obj = get_resource(rtype, rid)
            return self.send_json(200 if obj else 404, obj or {"error": "not_found"})
        if method == "POST" and not rid:
            return self.send_json(201, upsert_resource(rtype, self.body_json()))
        if method == "PUT" and rid:
            obj = self.body_json()
            obj["id"] = rid
            return self.send_json(200, upsert_resource(rtype, obj))
        if method == "DELETE" and rid:
            ok = delete_resource(rtype, rid)
            return self.send_json(200 if ok else 404, {"deleted": ok})
        return self.send_json(405, {"error": "method_not_allowed"})

    def conversation_action(self, cid, action):
        conv = get_resource("conversations", cid)
        if not conv:
            return self.send_json(404, {"error": "not_found"})
        if action == "read":
            conv["unread"] = 0
        else:
            b = self.body_json()
            conv.setdefault("messages", []).append(
                {"id": uid(), "sender": b.get("sender", "我"), "text": b.get("text", ""),
                 "date": now_iso(), "isMine": True})
        return self.send_json(200, upsert_resource("conversations", conv))


def main():
    seed_if_empty()
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    print(f"希沃云班后端已启动: http://0.0.0.0:{PORT}  (db={DB_PATH})")
    print("健康检查: curl http://127.0.0.1:%d/health" % PORT)
    server.serve_forever()


if __name__ == "__main__":
    main()
