USE parking_management_system;

-- ============================================================
-- 补充创建月卡表和出租记录表（这两个表在第4题已设计的8张表之外，
-- 是完整系统运行的必要表）
-- ============================================================

-- 月卡表
CREATE TABLE IF NOT EXISTS monthly_card (
    card_id         INT AUTO_INCREMENT PRIMARY KEY,
    user_id         INT           NOT NULL,
    vehicle_id      INT           NOT NULL,
    start_date      DATE          NOT NULL,
    end_date        DATE          NOT NULL,
    fee             DECIMAL(10,2) NOT NULL,
    status          ENUM('active','expired','cancelled') DEFAULT 'active',
    created_by      INT,
    created_at      DATETIME      DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id)    REFERENCES temp_user(user_id),
    FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id),
    FOREIGN KEY (created_by) REFERENCES property_admin(admin_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 停车位出租记录表
CREATE TABLE IF NOT EXISTS rental (
    rental_id       INT AUTO_INCREMENT PRIMARY KEY,
    space_id        INT           NOT NULL,
    owner_id        INT           NOT NULL,
    vehicle_id      INT,
    start_date      DATE          NOT NULL,
    end_date        DATE          NOT NULL,
    fee             DECIMAL(10,2) NOT NULL,
    status          ENUM('active','expired','cancelled') DEFAULT 'active',
    created_by      INT,
    created_at      DATETIME      DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (space_id)   REFERENCES parking_space(space_id),
    FOREIGN KEY (owner_id)   REFERENCES owner(owner_id),
    FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id),
    FOREIGN KEY (created_by) REFERENCES property_admin(admin_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 以下为测试数据插入
-- ============================================================

-- 1. 物业管理员测试数据
INSERT INTO property_admin (username, password, name, phone, email) VALUES
('admin_zhang', SHA2('Admin@123456', 256), '张伟', '13800138001', 'zhangwei@parking.com'),
('admin_li', SHA2('Admin@123456', 256), '李娜', '13800138002', 'lina@parking.com');

-- 2. 车场管理员测试数据
INSERT INTO parking_manager (username, password, name, phone, email) VALUES
('mgr_wang', SHA2('Park@123456', 256), '王强', '13900139001', 'wangqiang@parking.com'),
('mgr_zhao', SHA2('Park@123456', 256), '赵敏', '13900139002', 'zhaomin@parking.com');

-- 3. 业主测试数据
INSERT INTO owner (username, password, name, phone, email, building_no, room_no) VALUES
('owner_chen', SHA2('Owner@123', 256), '陈明', '13700137001', 'chenming@qq.com', '1栋', '101'),
('owner_liu', SHA2('Owner@123', 256), '刘芳', '13700137002', 'liufang@qq.com', '2栋', '502'),
('owner_huang', SHA2('Owner@123', 256), '黄磊', '13700137003', 'huanglei@qq.com', '3栋', '301');

-- 4. 临时用户测试数据
INSERT INTO temp_user (username, password, name, phone) VALUES
('user_sun', SHA2('User@123456', 256), '孙伟', '13600136001'),
('user_zhou', SHA2('User@123456', 256), '周洁', '13600136002'),
('user_wu', SHA2('User@123456', 256), '吴鹏', '13600136003'),
('user_zheng', SHA2('User@123456', 256), '郑丽', '13600136004');

-- 5. 停车位测试数据
INSERT INTO parking_space (space_number, location, space_type, status) VALUES
('A001', 'A区-地面1号', 'standard', 'available'),
('A002', 'A区-地面2号', 'standard', 'available'),
('A003', 'A区-地面3号', 'standard', 'available'),
('B001', 'B区-地下1号', 'large', 'available'),
('B002', 'B区-地下2号', 'large', 'available'),
('C001', 'C区-地面1号', 'small', 'available'),
('C002', 'C区-地面2号', 'small', 'available'),
('A004', 'A区-地面4号', 'standard', 'rented'),
('A005', 'A区-地面5号', 'standard', 'rented'),
('B003', 'B区-地下3号', 'large', 'available');

-- 6. 车辆测试数据
INSERT INTO vehicle (license_plate, vehicle_type, color, owner_id, user_id) VALUES
('京A12345', '轿车', '白色', 1, NULL),      -- 业主陈明
('京B67890', 'SUV', '黑色', 2, NULL),       -- 业主刘芳
('京C11111', '轿车', '红色', NULL, 1),       -- 临时用户孙伟
('京D22222', 'SUV', '蓝色', NULL, 2),       -- 临时用户周洁
('京E33333', '商务车', '灰色', NULL, 3),     -- 临时用户吴鹏
('京F44444', '轿车', '银色', NULL, 4),       -- 临时用户郑丽
('京A55555', '轿车', '绿色', 3, NULL),       -- 业主黄磊
('京D66666', 'SUV', '白色', NULL, 2);       -- 临时用户周洁（第二辆车）

-- 7. 收费标准测试数据
INSERT INTO fee_rate (rate_name, rate_per_hour, max_daily_fee, description, updated_by) VALUES
('标准临时停车收费', 4.00, 30.00, '小型车和标准车位，4元/小时，日封顶30元', 1);

-- 8. 月卡测试数据
INSERT INTO monthly_card (user_id, vehicle_id, start_date, end_date, fee, status, created_by) VALUES
(1, 3, '2026-05-01', '2026-05-31', 300.00, 'expired', 1),
(1, 3, '2026-06-01', '2026-06-30', 300.00, 'active', 1),
(2, 4, '2026-06-01', '2026-06-30', 300.00, 'active', 1);

-- 9. 出租记录测试数据
INSERT INTO rental (space_id, owner_id, vehicle_id, start_date, end_date, fee, status, created_by) VALUES
(8, 1, 1, '2026-05-01', '2026-12-31', 500.00, 'active', 1),
(9, 2, 2, '2026-05-01', '2026-12-31', 500.00, 'active', 1);

-- 10. 停车记录测试数据（模拟近7天的临时停车记录）
INSERT INTO parking_record (vehicle_id, license_plate, space_id,
                            entry_time, exit_time, duration, fee, status,
                            entry_operator, exit_operator) VALUES
-- 今日记录
(3, '京C11111', 1, '2026-05-30 08:15:00', '2026-05-30 10:45:00', 150, 12.00, 'completed', 1, 1),
(4, '京D22222', 2, '2026-05-30 09:00:00', '2026-05-30 12:30:00', 210, 16.00, 'completed', 1, 2),
(5, '京E33333', 3, '2026-05-30 10:30:00', '2026-05-30 14:00:00', 210, 16.00, 'completed', 2, 2),
(6, '京F44444', 4, '2026-05-30 11:00:00', NULL, NULL, NULL, 'parking', 1, NULL),
(3, '京C11111', 5, '2026-05-30 13:00:00', '2026-05-30 15:20:00', 140, 12.00, 'completed', 2, 1),
-- 昨日记录
(4, '京D22222', 1, '2026-05-29 07:30:00', '2026-05-29 18:00:00', 630, 30.00, 'completed', 1, 1),
(5, '京E33333', 2, '2026-05-29 14:00:00', '2026-05-29 16:00:00', 120, 8.00, 'completed', 2, 2),
(6, '京F44444', 3, '2026-05-29 09:00:00', '2026-05-29 20:30:00', 690, 30.00, 'completed', 1, 1),
-- 5月28日记录
(3, '京C11111', 4, '2026-05-28 10:00:00', '2026-05-28 11:30:00', 90, 8.00, 'completed', 2, 2),
(8, '京D66666', 5, '2026-05-28 15:00:00', '2026-05-28 17:00:00', 120, 8.00, 'completed', 1, 1),
-- 5月27日记录
(4, '京D22222', 1, '2026-05-27 08:00:00', '2026-05-27 19:00:00', 660, 30.00, 'completed', 1, 2),
(6, '京F44444', 2, '2026-05-27 16:00:00', '2026-05-27 18:45:00', 165, 12.00, 'completed', 2, 1);

-- 11. 通知公告测试数据
INSERT INTO notification (title, content, publisher_id, is_active) VALUES
('关于调整停车收费标准的通知', '自2026年6月1日起，临时停车费调整为5元/小时，每日封顶40元。请各位车主注意。', 1, 1),
('停车场系统升级维护通知', '本停车场将于2026年6月5日凌晨2:00-4:00进行系统维护，届时暂停服务，请提前做好安排。', 1, 1),
('月卡到期提醒', '请持有5月月卡的用户尽快到物业处办理续费手续，以免影响正常停车。', 2, 1),
('端午节假期停车优惠活动', '端午节期间（6月10日-6月12日），临时停车享受8折优惠。祝大家节日愉快！', 1, 0);
