-- ============================================================
-- 补充表：月卡表和出租记录表
-- 注意：在 01_create_database.sql 之后执行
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
