-- 触发器：车辆入场时自动分配空闲停车位并更新车位状态
-- 场景：当插入新的停车记录（车辆入场）时，自动将对应停车位状态改为"已占用"

DELIMITER $$

CREATE TRIGGER trg_after_parking_entry
AFTER INSERT ON parking_record
FOR EACH ROW
BEGIN
    -- 当新插入的记录状态为 'parking'（车辆在场）时
    IF NEW.status = 'parking' THEN
        -- 更新对应的停车位状态为维护中（表示被占用）
        UPDATE parking_space
        SET status = 'maintenance'
        WHERE space_id = NEW.space_id;

        -- 记录入场日志（可选，用于审计）
        INSERT INTO system_log (log_type, description, created_at)
        VALUES ('vehicle_entry',
                CONCAT('车辆 ', NEW.license_plate, ' 入场，分配车位 ',
                       (SELECT space_number FROM parking_space
                        WHERE space_id = NEW.space_id)),
                NOW());
    END IF;
END$$

DELIMITER ;

-- 说明：system_log表（审计日志表）需提前创建
CREATE TABLE IF NOT EXISTS system_log (
    log_id      INT AUTO_INCREMENT PRIMARY KEY,
    log_type    VARCHAR(50)      NOT NULL,
    description TEXT             NOT NULL,
    created_at  DATETIME         DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

