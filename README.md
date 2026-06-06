# 停车管理系统

## 目录结构

```
停车管理系统代码/
├── sql/
│   ├── 01_create_database.sql      # 数据库 + 8张核心表
│   ├── 02_additional_tables.sql    # 月卡表 + 出租记录表
│   ├── 03_test_data.sql            # 完整测试数据
│   ├── 04_stored_procedure.sql     # 费用计算存储过程
│   ├── 05_trigger.sql              # 入场触发器 + 日志表
│   ├── 06_views.sql                # 2个视图
│   ├── 07_queries_and_dml.sql      # 4单表 + 4多表查询 + DML操作
│   └── 08_security_grants.sql      # 权限管理 GRANT 语句
├── backend/
│   └── app.py                      # Flask 后端应用
├── templates/
│   ├── base.html                   # 基础模板
│   ├── login.html                  # 登录页面
│   ├── admin_dashboard.html        # 管理员控制台
│   ├── parking_records.html        # 停车记录管理（含学号姓名标识位）
│   ├── statistics.html             # 统计报表
│   ├── fee_management.html         # 收费标准管理
│   ├── notifications.html          # 通知公告管理
│   └── user_dashboard.html         # 用户端仪表盘
├── requirements.txt                # Python 依赖
└── README.md                       # 本说明文件
```

## 环境要求

- Python 3.9+
- MySQL 8.0+
- pip

## 部署步骤

### 第一步：安装 Python 依赖
```bash
cd 停车管理系统代码
pip install -r requirements.txt
```

### 第二步：初始化 MySQL 数据库
登录 MySQL 命令行，按顺序执行 SQL 文件：
```sql
SOURCE sql/01_create_database.sql;
SOURCE sql/02_additional_tables.sql;
SOURCE sql/03_test_data.sql;
SOURCE sql/04_stored_procedure.sql;
SOURCE sql/05_trigger.sql;
SOURCE sql/06_views.sql;
```
可选：如需设置安全权限，执行
```sql
SOURCE sql/08_security_grants.sql;
```

### 第三步：配置数据库连接
编辑 `backend/app.py`，找到 `DB_CONFIG` 字典，修改为你的 MySQL 配置：
```python
DB_CONFIG = {
    'host': 'localhost',
    'user': '你的MySQL用户名',
    'password': '你的MySQL密码',
    'database': 'parking_management_system',
    'charset': 'utf8mb4',
    'cursorclass': pymysql.cursors.DictCursor
}
```

### 第四步：创建模板文件夹并启动服务
```bash
cd backend
python app.py
```

### 第五步：打开浏览器
访问 `http://localhost:5001`，使用以下测试账号登录：

| 用户名 | 密码 | 角色 |
|--------|------|------|
| admin_zhang | Admin@123456 | 物业管理员（全部权限） |
| mgr_wang | Park@123456 | 车场管理员（车辆进出管理） |
| owner_chen | Owner@123 | 业主 |
| user_sun | User@123456 | 临时用户 |

## 答题截图要求

运行系统后截图以下页面并粘贴到答题页：
1. 登录页面
2. 管理员控制台（显示今日统计数据）
3. ★ 停车记录管理页 —— 此页面顶部醒目显示学号和姓名
4. 统计报表页（每日收费统计视图）
5. 收费标准管理页（含修改功能）
6. 通知公告管理页（含发布/删除功能）
7. 用户端仪表盘（查看通知和个人信息）
