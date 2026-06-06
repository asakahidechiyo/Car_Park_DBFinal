-- 【视图1】临时停车费用明细视图
-- 场景：方便管理员和用户快速查看完整的停车费用明细

CREATE VIEW v_temp_parking_fee_detail AS
SELECT
    pr.record_id                                    AS 记录编号,
    pr.license_plate                                AS 车牌号,
    v.vehicle_type                                  AS 车辆类型,
    ps.space_number                                 AS 车位编号,
    pr.entry_time                                   AS 入场时间,
    pr.exit_time                                    AS 出场时间,
    pr.duration                                     AS 停车时长_分钟,
    CONCAT(FLOOR(pr.duration / 60), '时',
           MOD(pr.duration, 60), '分')              AS 停车时长_格式化,
    pr.fee                                          AS 停车费用_元,
    pr.status                                       AS 记录状态,
    entry_pm.name                                   AS 入场操作员,
    exit_pm.name                                    AS 出场操作员
FROM parking_record pr
JOIN vehicle v            ON pr.vehicle_id = v.vehicle_id
JOIN parking_space ps     ON pr.space_id = ps.space_id
LEFT JOIN parking_manager entry_pm ON pr.entry_operator = entry_pm.manager_id
LEFT JOIN parking_manager exit_pm  ON pr.exit_operator = exit_pm.manager_id
WHERE v.owner_id IS NULL    -- 仅临时用户（非业主）
ORDER BY pr.entry_time DESC;

-- 使用视图查询
SELECT * FROM v_temp_parking_fee_detail WHERE 记录状态 = 'completed';


-- 【视图2】每日收费统计视图
-- 场景：物业管理员通过此视图快速查看每日收入报表

CREATE VIEW v_daily_revenue_report AS
SELECT
    DATE(exit_time)                                 AS 日期,
    COUNT(*)                                        AS 停车次数,
    COALESCE(SUM(duration), 0)                      AS 总时长_分钟,
    COALESCE(SUM(fee), 0)                           AS 总收入_元,
    COALESCE(ROUND(AVG(fee), 2), 0)                 AS 平均每单_元,
    COUNT(DISTINCT exit_operator)                   AS 当班收费员数
FROM parking_record
WHERE status = 'completed'
  AND exit_time IS NOT NULL
GROUP BY DATE(exit_time)
ORDER BY 日期 DESC;

-- 使用视图查询
SELECT * FROM v_daily_revenue_report LIMIT 30;
