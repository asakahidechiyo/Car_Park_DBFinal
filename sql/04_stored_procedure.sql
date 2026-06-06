-- 存储过程：计算临时停车费用并完成离场操作
-- 场景：车场管理员在车辆出场时调用此存储过程，自动计算费用

DELIMITER $$

CREATE PROCEDURE CalculateAndChargeParkingFee(
    IN  p_record_id       INT,
    IN  p_exit_operator   INT,
    OUT p_total_fee       DECIMAL(10,2),
    OUT p_duration_min    INT,
    OUT p_message         VARCHAR(200)
)
BEGIN
    DECLARE v_entry_time      DATETIME;
    DECLARE v_rate_per_hour   DECIMAL(10,2);
    DECLARE v_max_daily_fee   DECIMAL(10,2);
    DECLARE v_duration_hours  DECIMAL(10,2);
    DECLARE v_record_status   VARCHAR(20);

    -- 开启事务
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = '错误：费用计算失败，事务已回滚';
        SET p_total_fee = 0;
        SET p_duration_min = 0;
    END;

    START TRANSACTION;

    -- 获取停车记录信息
    SELECT entry_time, status
    INTO v_entry_time, v_record_status
    FROM parking_record
    WHERE record_id = p_record_id
    FOR UPDATE;  -- 行级锁，防止并发修改

    -- 检查记录状态
    IF v_record_status = 'completed' THEN
        SET p_message = '该车辆已离场，无需重复操作';
        SET p_total_fee = 0;
        SET p_duration_min = 0;
        ROLLBACK;
    ELSE
        -- 获取当前收费标准（取最新的费率）
        SELECT rate_per_hour, max_daily_fee
        INTO v_rate_per_hour, v_max_daily_fee
        FROM fee_rate
        ORDER BY updated_at DESC
        LIMIT 1;

        -- 计算停车时长（分钟）
        SET p_duration_min = TIMESTAMPDIFF(MINUTE, v_entry_time, NOW());

        -- 计算费用：按小时计费，不足1小时按1小时算，每日有封顶
        SET v_duration_hours = CEIL(p_duration_min / 60.0);
        SET p_total_fee = LEAST(v_duration_hours * v_rate_per_hour, v_max_daily_fee);

        -- 更新停车记录
        UPDATE parking_record
        SET exit_time      = NOW(),
            duration       = p_duration_min,
            fee            = p_total_fee,
            status         = 'completed',
            exit_operator  = p_exit_operator
        WHERE record_id = p_record_id;

        -- 更新停车位状态为空闲
        UPDATE parking_space
        SET status = 'available'
        WHERE space_id = (SELECT space_id FROM parking_record
                          WHERE record_id = p_record_id);

        -- 提交事务
        COMMIT;

        SET p_message = CONCAT('收费成功！停车时长：', p_duration_min,
                               '分钟，费用：', p_total_fee, '元');
    END IF;
END$$

DELIMITER ;

-- 调用示例
CALL CalculateAndChargeParkingFee(1, 2, @fee, @duration, @msg);
SELECT @fee AS 费用, @duration AS 时长_分钟, @msg AS 结果消息;
