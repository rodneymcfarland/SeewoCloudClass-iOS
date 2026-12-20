"""后端接口自测：python3 -m unittest discover -s Backend/tests -v（在工程根目录）"""
import json
import os
import subprocess
import sys
import tempfile
import time
import unittest
import urllib.request
import urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = "http://127.0.0.1:18099"


def call(method, path, body=None, token=None):
    req = urllib.request.Request(BASE + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Content-Type": "application/json",
                                          **({"Authorization": f"Bearer {token}"} if token else {})})
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read())


class ApiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp()
        env = {**os.environ, "PORT": "18099", "DB_PATH": os.path.join(cls.tmp, "t.db")}
        cls.proc = subprocess.Popen([sys.executable, os.path.join(ROOT, "server.py")],
                                    env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(50):
            try:
                if call("GET", "/health")[0] == 200:
                    break
            except Exception:
                time.sleep(0.1)

    @classmethod
    def tearDownClass(cls):
        cls.proc.terminate()

    def test_full_flow(self):
        self.assertEqual(call("GET", "/class/bootstrap")[0], 401)  # 未登录拦截
        status, data = call("POST", "/auth/login",
                            {"name": "李老师", "role": "教师", "phone": "13800000000", "code": "1234"})
        self.assertEqual(status, 200)
        token = data["token"]
        status, boot = call("GET", "/class/bootstrap", token=token)
        self.assertEqual(status, 200)
        self.assertEqual(len(boot["students"]), 16)
        self.assertEqual(len(boot["lessons"]), 30)
        # 发布通知
        status, notice = call("POST", "/class/notices",
                              {"title": "测试通知", "body": "正文", "author": "李老师",
                               "date": "2026-12-20T00:00:00Z", "isPinned": False,
                               "isFullscreenPoster": False, "category": "通知"}, token)
        self.assertEqual(status, 201)
        # 请假审批 -> 学生考勤变为请假
        leave = boot["leaves"][0]
        status, decided = call("POST", f"/class/leaves/{leave['id']}/decision",
                               {"approved": True}, token)
        self.assertEqual(decided["status"], "已通过")
        _, students = call("GET", "/class/students", token=token)
        self.assertEqual([s for s in students if s["name"] == leave["studentName"]][0]["attendance"], "请假")
        # 删除通知
        self.assertEqual(call("DELETE", f"/class/notices/{notice['id']}", token=token)[0], 200)


if __name__ == "__main__":
    unittest.main()
