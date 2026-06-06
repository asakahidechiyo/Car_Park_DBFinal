"""
停车管理系统 - Flask 后端应用
"""
from flask import Flask, render_template, request, jsonify, session, redirect, url_for
from flask_cors import CORS
import pymysql
import hashlib
from datetime import datetime, date, timedelta
from functools import wraps
from decimal import Decimal

app = Flask(__name__)
app.secret_key = 'parking_system_secret_key_2026'
CORS(app)

# ============ 数据库配置 ============
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',
    'password': '',
    'database': 'parking_management_system',
    'charset': 'utf8mb4',
    'cursorclass': pymysql.cursors.DictCursor
}


def get_db():
    """获取数据库连接"""
    return pymysql.connect(**DB_CONFIG)


def login_required(role=None):
    """登录验证装饰器"""
    def decorator(f):
        @wraps(f)
        def wrapper(*args, **kwargs):
            if 'user_id' not in session:
                if request.is_json:
                    return jsonify({'code': 401, 'msg': '请先登录'}), 401
                return redirect(url_for('login_page'))
            if role and session.get('role') != role:
                if request.is_json:
                    return jsonify({'code': 403, 'msg': '无权访问'}), 403
                return redirect(url_for('login_page'))
            return f(*args, **kwargs)
        return wrapper
    return decorator


# ============ 页面路由 ============

@app.route('/')
def login_page():
    """登录页面"""
    return render_template('login.html')


@app.route('/admin/dashboard')
@login_required()
def admin_dashboard():
    """管理员控制台页面"""
    return render_template('admin_dashboard.html',
                           user_name=session.get('user_name'),
                           role=session.get('role'))


@app.route('/admin/parking-records')
@login_required()
def parking_records_page():
    """停车记录管理页面"""
    return render_template('parking_records.html',
                           user_name=session.get('user_name'),
                           role=session.get('role'))


@app.route('/admin/fee-management')
@login_required(role='property_admin')
def fee_management_page():
    """收费标准管理页面"""
    return render_template('fee_management.html',
                           user_name=session.get('user_name'))


@app.route('/admin/statistics')
@login_required()
def statistics_page():
    """统计报表页面"""
    return render_template('statistics.html',
                           user_name=session.get('user_name'),
                           role=session.get('role'))


@app.route('/admin/notifications')
@login_required(role='property_admin')
def notifications_page():
    """通知公告管理页面"""
    return render_template('notifications.html',
                           user_name=session.get('user_name'))


@app.route('/user/dashboard')
@login_required()
def user_dashboard():
    """用户端仪表盘"""
    return render_template('user_dashboard.html',
                           user_name=session.get('user_name'))


# ============ API路由：登录认证 ============

@app.route('/api/login', methods=['POST'])
def api_login():
    """用户登录API"""
    data = request.get_json()
    username = data.get('username', '').strip()
    password = data.get('password', '')

    if not username or not password:
        return jsonify({'code': 400, 'msg': '请输入用户名和密码'})

    password_hash = hashlib.sha256(password.encode()).hexdigest()

    conn = get_db()
    try:
        with conn.cursor() as cursor:
            # 检查物业管理员
            cursor.execute(
                "SELECT admin_id, name, 'property_admin' AS role FROM property_admin "
                "WHERE username = %s AND password = %s",
                (username, password_hash))
            user = cursor.fetchone()

            # 检查车场管理员
            if not user:
                cursor.execute(
                    "SELECT manager_id, name, 'parking_manager' AS role FROM parking_manager "
                    "WHERE username = %s AND password = %s",
                    (username, password_hash))
                user = cursor.fetchone()

            # 检查业主
            if not user:
                cursor.execute(
                    "SELECT owner_id, name, 'owner' AS role FROM owner "
                    "WHERE username = %s AND password = %s",
                    (username, password_hash))
                user = cursor.fetchone()

            # 检查临时用户
            if not user:
                cursor.execute(
                    "SELECT user_id, name, 'temp_user' AS role FROM temp_user "
                    "WHERE username = %s AND password = %s",
                    (username, password_hash))
                user = cursor.fetchone()

        if user:
            # 统一处理不同表的ID字段
            id_field_map = {
                'property_admin': 'admin_id',
                'parking_manager': 'manager_id',
                'owner': 'owner_id',
                'temp_user': 'user_id'
            }
            id_field = id_field_map.get(user['role'], 'admin_id')
            session['user_id'] = user[id_field]
            session['user_name'] = user['name']
            session['role'] = user['role']

            return jsonify({
                'code': 200,
                'msg': '登录成功',
                'data': {
                    'name': user['name'],
                    'role': user['role'],
                    'redirect': '/admin/dashboard' if user['role'] in
                        ('property_admin', 'parking_manager') else '/user/dashboard'
                }
            })
        else:
            return jsonify({'code': 401, 'msg': '用户名或密码错误'})

    except Exception as e:
        return jsonify({'code': 500, 'msg': f'服务器错误: {str(e)}'})
    finally:
        conn.close()


@app.route('/api/logout', methods=['POST'])
def api_logout():
    """退出登录"""
    session.clear()
    return jsonify({'code': 200, 'msg': '已退出登录'})


# ============ API路由：停车记录管理 ============

@app.route('/api/parking-records', methods=['GET'])
@login_required()
def api_get_parking_records():
    """查询停车记录（支持多条件筛选）"""
    status_filter = request.args.get('status', '')
    date_from = request.args.get('date_from', '')
    date_to = request.args.get('date_to', '')
    license_plate = request.args.get('license_plate', '')
    page = int(request.args.get('page', 1))
    page_size = int(request.args.get('page_size', 20))

    conditions = []
    params = []

    if status_filter:
        conditions.append("pr.status = %s")
        params.append(status_filter)
    if date_from:
        conditions.append("DATE(pr.entry_time) >= %s")
        params.append(date_from)
    if date_to:
        conditions.append("DATE(pr.entry_time) <= %s")
        params.append(date_to)
    if license_plate:
        conditions.append("pr.license_plate LIKE %s")
        params.append(f'%{license_plate}%')

    where_clause = " AND ".join(conditions) if conditions else "1=1"

    conn = get_db()
    try:
        with conn.cursor() as cursor:
            # 查询总数
            cursor.execute(
                f"SELECT COUNT(*) AS total FROM parking_record pr "
                f"JOIN vehicle v ON pr.vehicle_id = v.vehicle_id "
                f"WHERE {where_clause}", params)
            total = cursor.fetchone()['total']

            # 查询数据（多表联查）
            offset = (page - 1) * page_size
            sql = f"""
                SELECT pr.record_id, pr.license_plate, v.vehicle_type, v.color,
                       ps.space_number, ps.location,
                       pr.entry_time, pr.exit_time, pr.duration, pr.fee, pr.status,
                       entry_pm.name AS entry_operator_name,
                       exit_pm.name AS exit_operator_name,
                       CASE WHEN v.owner_id IS NOT NULL THEN '业主' ELSE '临时用户' END
                           AS user_type
                FROM parking_record pr
                JOIN vehicle v ON pr.vehicle_id = v.vehicle_id
                JOIN parking_space ps ON pr.space_id = ps.space_id
                LEFT JOIN parking_manager entry_pm ON pr.entry_operator = entry_pm.manager_id
                LEFT JOIN parking_manager exit_pm ON pr.exit_operator = exit_pm.manager_id
                WHERE {where_clause}
                ORDER BY pr.entry_time DESC
                LIMIT %s OFFSET %s
            """
            cursor.execute(sql, params + [page_size, offset])
            records = cursor.fetchall()

            # 处理datetime序列化
            for r in records:
                for key, val in r.items():
                    if isinstance(val, (datetime, date)):
                        r[key] = val.strftime('%Y-%m-%d %H:%M:%S')
                    elif isinstance(val, Decimal):
                        r[key] = float(val)
                    elif val is None:
                        r[key] = ''

        return jsonify({
            'code': 200,
            'data': {
                'records': records,
                'total': total,
                'page': page,
                'page_size': page_size
            }
        })
    except Exception as e:
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


@app.route('/api/parking-records/entry', methods=['POST'])
@login_required(role='parking_manager')
def api_vehicle_entry():
    """车辆入场登记（单表插入）"""
    data = request.get_json()
    license_plate = data.get('license_plate', '').strip()
    space_id = data.get('space_id')

    if not license_plate or not space_id:
        return jsonify({'code': 400, 'msg': '请输入车牌号和车位编号'})

    conn = get_db()
    try:
        with conn.cursor() as cursor:
            # 查找或创建车辆
            cursor.execute(
                "SELECT vehicle_id FROM vehicle WHERE license_plate = %s",
                (license_plate,))
            vehicle = cursor.fetchone()

            if not vehicle:
                cursor.execute(
                    "INSERT INTO vehicle (license_plate, vehicle_type) VALUES (%s, '临时车辆')",
                    (license_plate,))
                vehicle_id = cursor.lastrowid
            else:
                vehicle_id = vehicle['vehicle_id']

            # 检查车位是否可用
            cursor.execute(
                "SELECT status FROM parking_space WHERE space_id = %s FOR UPDATE",
                (space_id,))
            space = cursor.fetchone()
            if not space or space['status'] != 'available':
                conn.rollback()
                return jsonify({'code': 400, 'msg': '该车位不可用'})

            # 创建停车记录
            cursor.execute(
                """INSERT INTO parking_record
                   (vehicle_id, license_plate, space_id, entry_time,
                    status, entry_operator)
                   VALUES (%s, %s, %s, NOW(), 'parking', %s)""",
                (vehicle_id, license_plate, space_id, session['user_id']))
            record_id = cursor.lastrowid

            # 更新车位状态
            cursor.execute(
                "UPDATE parking_space SET status = 'maintenance' WHERE space_id = %s",
                (space_id,))

            conn.commit()
            return jsonify({'code': 200, 'msg': '车辆入场登记成功', 'data': {'record_id': record_id}})
    except Exception as e:
        conn.rollback()
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


@app.route('/api/parking-records/exit/<int:record_id>', methods=['PUT'])
@login_required(role='parking_manager')
def api_vehicle_exit(record_id):
    """车辆离场收费（调用存储过程）"""
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "CALL CalculateAndChargeParkingFee(%s, %s, @fee, @duration, @msg)",
                (record_id, session['user_id']))
            cursor.execute("SELECT @fee AS fee, @duration AS duration, @msg AS msg")
            result = cursor.fetchone()
            conn.commit()

            return jsonify({
                'code': 200,
                'msg': result['msg'],
                'data': {
                    'fee': float(result['fee']) if result['fee'] else 0,
                    'duration': result['duration'] or 0
                }
            })
    except Exception as e:
        conn.rollback()
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


# ============ API路由：收费标准管理 ============

@app.route('/api/fee-rates', methods=['GET'])
@login_required()
def api_get_fee_rates():
    """查询收费标准"""
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """SELECT fr.*, pa.name AS updated_by_name
                   FROM fee_rate fr
                   LEFT JOIN property_admin pa ON fr.updated_by = pa.admin_id
                   ORDER BY fr.updated_at DESC""")
            rates = cursor.fetchall()
            for r in rates:
                for key, val in r.items():
                    if isinstance(val, (datetime, date)):
                        r[key] = val.strftime('%Y-%m-%d %H:%M:%S')
                    elif isinstance(val, Decimal):
                        r[key] = float(val)
        return jsonify({'code': 200, 'data': rates})
    except Exception as e:
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


@app.route('/api/fee-rates/<int:rate_id>', methods=['PUT'])
@login_required(role='property_admin')
def api_update_fee_rate(rate_id):
    """修改收费标准（数据修改）"""
    data = request.get_json()
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """UPDATE fee_rate
                   SET rate_per_hour = %s, max_daily_fee = %s,
                       description = %s, updated_by = %s, updated_at = NOW()
                   WHERE rate_id = %s""",
                (data['rate_per_hour'], data['max_daily_fee'],
                 data.get('description', ''), session['user_id'], rate_id))
            conn.commit()
            return jsonify({'code': 200, 'msg': '收费标准更新成功'})
    except Exception as e:
        conn.rollback()
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


# ============ API路由：统计查询 ============

@app.route('/api/statistics/daily', methods=['GET'])
@login_required()
def api_daily_statistics():
    """查询每日收费统计（使用视图 view v_daily_revenue_report）"""
    days = int(request.args.get('days', 7))
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT * FROM v_daily_revenue_report LIMIT %s", (days,))
            stats = cursor.fetchall()
            for s in stats:
                for key, val in s.items():
                    if isinstance(val, (datetime, date)):
                        s[key] = val.strftime('%Y-%m-%d')
                    elif isinstance(val, Decimal):
                        s[key] = float(val)
                    elif val is None:
                        s[key] = 0
        return jsonify({'code': 200, 'data': stats})
    except Exception as e:
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


@app.route('/api/statistics/today', methods=['GET'])
@login_required()
def api_today_statistics():
    """查询本日临时停车统计"""
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT
                    COUNT(*) AS total_count,
                    COALESCE(SUM(fee), 0) AS total_fee,
                    COALESCE(ROUND(AVG(fee), 2), 0) AS avg_fee,
                    COALESCE(SUM(duration), 0) AS total_duration,
                    COUNT(CASE WHEN status = 'parking' THEN 1 END) AS current_parking
                FROM parking_record
                WHERE DATE(entry_time) = CURDATE()
            """)
            result = cursor.fetchone()
            for key, val in result.items():
                if isinstance(val, Decimal):
                    result[key] = float(val)
                elif val is None:
                    result[key] = 0
        return jsonify({'code': 200, 'data': result})
    except Exception as e:
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


# ============ API路由：通知公告 ============

@app.route('/api/notifications', methods=['GET'])
@login_required()
def api_get_notifications():
    """查询通知公告"""
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """SELECT n.*, pa.name AS publisher_name
                   FROM notification n
                   LEFT JOIN property_admin pa ON n.publisher_id = pa.admin_id
                   WHERE n.is_active = 1
                   ORDER BY n.published_at DESC""")
            notifications = cursor.fetchall()
            for n in notifications:
                for key, val in n.items():
                    if isinstance(val, (datetime, date)):
                        n[key] = val.strftime('%Y-%m-%d %H:%M:%S')
        return jsonify({'code': 200, 'data': notifications})
    except Exception as e:
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


@app.route('/api/notifications', methods=['POST'])
@login_required(role='property_admin')
def api_create_notification():
    """发布通知公告"""
    data = request.get_json()
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """INSERT INTO notification (title, content, publisher_id)
                   VALUES (%s, %s, %s)""",
                (data['title'], data['content'], session['user_id']))
            conn.commit()
            return jsonify({'code': 200, 'msg': '通知发布成功'})
    except Exception as e:
        conn.rollback()
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


@app.route('/api/notifications/<int:notif_id>', methods=['DELETE'])
@login_required(role='property_admin')
def api_delete_notification(notif_id):
    """删除通知公告（数据删除）"""
    conn = get_db()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "DELETE FROM notification WHERE notification_id = %s", (notif_id,))
            conn.commit()
            return jsonify({'code': 200, 'msg': '通知删除成功'})
    except Exception as e:
        conn.rollback()
        return jsonify({'code': 500, 'msg': str(e)})
    finally:
        conn.close()


# ============ 启动应用 ============
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5001, debug=True)

