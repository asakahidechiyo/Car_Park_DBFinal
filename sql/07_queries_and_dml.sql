-- 【单表查询1】查询所有空闲状态的停车位
-- 场景：物业管理员查看当前可用的停车位
SELECT space_id, space_number, location, space_type, status
FROM parking_space
WHERE status = 'available'
ORDER BY space_number;

-- 【单表查询2】查询临时停车计费单价
-- 场景：管理员查询当前系统的收费标准
SELECT rate_id, rate_name, rate_per_hour, max_daily_fee, description
FROM fee_rate
ORDER BY updated_at DESC;

-- 【单表查询3】查询所有有效期内的月卡信息
-- 场景：物业管理员查看当前有效的月卡
SELECT card_id, user_id, vehicle_id, start_date, end_date, fee, status
FROM monthly_card
WHERE status = 'active'
  AND end_date >= CURDATE()
ORDER BY end_date;

-- 【单表查询4】查询今日入场的所有车辆记录
-- 场景：车场管理员查看今日车辆入场情况（在场状态）
SELECT record_id, license_plate, entry_time, space_id, status
FROM parking_record
WHERE status = 'parking'
  AND DATE(entry_time) = CURDATE()

-- 【多表查询1】统计本日临时停车的次数和费用情况
-- 场景：物业管理员统计今日临时停车收入
SELECT
    COUNT(*)                                    AS 本日停车次数,
    COALESCE(SUM(fee), 0)                       AS 本日总费用,
    COALESCE(ROUND(AVG(fee), 2), 0)             AS 平均费用,
    COALESCE(MAX(fee), 0)                       AS 最高费用,
    COALESCE(MIN(fee), 0)                       AS 最低费用
FROM parking_record
WHERE DATE(entry_time) = CURDATE()
  AND status = 'completed';

-- 【多表查询2】查询每辆临时停车车辆的停车明细
-- 场景：车场管理员查看完整停车记录
SELECT
    pr.record_id,
    pr.license_plate,
    v.vehicle_type,
    v.color,
    ps.space_number,
    ps.location,
    pr.entry_time,
    pr.exit_time,
    pr.duration,
    pr.fee,
    pm.name                                     AS exit_operator_name
FROM parking_record pr
JOIN vehicle v        ON pr.vehicle_id = v.vehicle_id
JOIN parking_space ps ON pr.space_id = ps.space_id
LEFT JOIN parking_manager pm ON pr.exit_operator = pm.manager_id
WHERE pr.status = 'completed'
  AND v.owner_id IS NULL              -- 只查询临时用户（非业主）
ORDER BY pr.entry_time DESC
LIMIT 100;

-- 【多表查询3】查询本日各班次收费员的收费汇总
-- 场景：物业管理员统计各车场管理员今日收费情况
SELECT
    pm.manager_id,
    pm.name                                     AS 收费员姓名,
    COUNT(*)                                    AS 处理车辆数,
    COALESCE(SUM(pr.fee), 0)                    AS 收费总额,
    COALESCE(ROUND(AVG(pr.fee), 2), 0)           AS 平均收费
FROM parking_record pr
JOIN parking_manager pm ON pr.exit_operator = pm.manager_id
WHERE DATE(pr.exit_time) = CURDATE()
  AND pr.status = 'completed'
GROUP BY pm.manager_id, pm.name
ORDER BY 收费总额 DESC;

-- 【多表查询4】查询各类车辆的停车频次和总消费
-- 场景：物业管理员分析不同类型的临时车辆停车情况
SELECT
    CASE
        WHEN v.vehicle_type IS NULL OR v.vehicle_type = '' THEN '未知类型'
        ELSE v.vehicle_type
    END                                         AS 车辆类型,
    COUNT(*)                                    AS 停车次数,
    COALESCE(SUM(pr.duration), 0)               AS 累计时长_分钟,
    COALESCE(SUM(pr.fee), 0)                    AS 累计费用,
    COALESCE(ROUND(AVG(pr.duration), 0), 0)     AS 平均时长_分钟
FROM parking_record pr
JOIN vehicle v ON pr.vehicle_id = v.vehicle_id
WHERE pr.status = 'completed'
  AND v.owner_id IS NULL              -- 仅统计临时车辆
  AND pr.exit_time >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY 车辆类型
ORDER BY 停车次数 DESC;

-- 【数据插入】物业管理员为临时用户办理月卡
-- 场景：物业管理员 admin_id=1 为临时用户 user_id=2 办理月卡
INSERT INTO monthly_card (user_id, vehicle_id, start_date, end_date,
                          fee, status, created_by)
VALUES (2, 3, '2026-06-01', '2026-06-30', 300.00, 'active', 1);

-- 验证插入结果
SELECT * FROM monthly_card WHERE card_id = LAST_INSERT_ID();


-- 【数据修改】物业管理员修改临时停车计费单价
-- 场景：物业管理员将每小时停车费调整为 5.00 元/小时，日封顶 40.00 元
UPDATE fee_rate
SET rate_per_hour = 5.00,
    max_daily_fee = 40.00,
    description    = '2026年6月起执行新收费标准',
    updated_by     = 1,
    updated_at     = NOW()
WHERE rate_id = 1;

-- 验证修改结果
SELECT * FROM fee_rate WHERE rate_id = 1;


-- 【数据删除】物业管理员删除过期的通知公告
-- 场景：删除发布时间超过180天且未启用的通知
DELETE FROM notification
WHERE is_active = 0
  AND published_at < DATE_SUB(CURDATE(), INTERVAL 180 DAY);

-- 验证删除结果（查看剩余的通知数量）
SELECT COUNT(*) AS 剩余通知数 FROM notification;
