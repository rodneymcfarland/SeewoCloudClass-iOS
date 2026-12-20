# 希沃云班 · iOS 完整工程（SwiftUI）

原生 SwiftUI 实现的「希沃云班」风格智慧班级 App，教师 / 家长 / 学生三角色，开箱即用（内置演示数据 + 本地持久化），并含可直接部署的后端服务。

## 运行

1. 用 Xcode 15+（推荐 16）打开 `SeewoCloudClass.xcodeproj`
2. 选择 iPhone 模拟器（iOS 17+），⌘R 运行
3. 登录页点「一键体验演示账号」，或输入任意 11 位手机号 + 4 位验证码
4. 真机运行：在 Signing & Capabilities 里选择你的开发团队，并把 Bundle ID `com.example.SeewoCloudClass` 改成自己的

## 功能清单

| 模块 | 功能 |
|---|---|
| 登录 | 教师/家长/学生三角色、手机号+验证码（演示）、一键体验 |
| 首页 | 班级概览（应到/实到/请假/班牌状态）、8 个快捷入口、待审批提醒、今日课程、通知、积分榜 |
| 课表 | 周一至周五课表、教师添加/左滑删除课程 |
| 考勤 | 已到/迟到/缺勤/请假统计筛选、搜索、点按修改状态、到校率 |
| 请假 | 家长提交（选学生/类型/日期/事由）、教师审批/驳回、通过后同步电子假条并更新考勤 |
| 通知海报 | 发布通知、置顶、班牌全屏霸屏海报、详情、删除 |
| 家校消息 | 会话列表未读角标、聊天、留言同步班牌提示 |
| 班级相册 | 相册网格、从系统相册选图上传、详情、删除 |
| 综合评价 | 积分排行榜、教师加减分点评（快捷表扬/提醒）、评价记录 |
| 班级 | 班训编辑、成员列表、学生详情（学期目标/家长信息/评价记录） |
| 值日 | 每周值日安排、完成打勾 |
| 设备管控 | 云班牌/智慧黑板在线状态、电源、海报模式、音量、亮度、远程重启 |
| 我的 | 身份切换、通知开关、服务器设置、恢复演示数据、退出登录 |

所有增删改都会通过 `AppStore` 持久化到本地（UserDefaults JSON 快照），重启 App 不丢失。

## 工程结构

```
SeewoCloudClass/
├── App/SeewoCloudClassApp.swift        # 入口
├── Models/Models.swift                 # 全部数据模型（Codable）
├── Services/
│   ├── AppStore.swift                  # 状态管理 + 演示数据 + 持久化
│   └── APIClient.swift                 # 后端接口层（URLSession）
├── Views/                              # 12 个 SwiftUI 页面文件
└── Resources/                          # Info.plist、App 图标、主题色
SeewoCloudClassTests/                   # 单元测试
```

## 后端（已接入，可直接运行）

工程内含完整后端 `Backend/`（Python 零依赖 + SQLite + 令牌鉴权），iOS 端已完成对接：

```bash
cd Backend && python3 server.py     # 或 docker compose up -d --build
curl http://127.0.0.1:8080/health   # 验证启动
```

App 内「我的 → 服务器设置」打开「启用后端同步」，模拟器地址填 `http://127.0.0.1:8080`（真机填电脑局域网 IP），测试连接成功后退出重新登录，即从后端拉取数据，之后所有增删改自动同步。接口表、配置与上线建议见 `Backend/README.md`；接口自测：`python3 -m unittest discover -s Backend/tests -v`。

> 说明：希沃官方服务（云班牌/希沃魔方）接口需要学校或合作方授权，本工程不内置任何官方账号与凭据；演示数据均为虚构。正式上架请使用自有品牌与授权接口，并遵守 App Store 审核规范。
