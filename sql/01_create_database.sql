-- ============================================================
-- 创建数据库
-- ============================================================
CREATE DATABASE parking_management_system
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE parking_management_system;

-- ============================================================
-- 1. 物业管理员表（被 fee_rate 表引用，需先创建）
-- ============================================================
CREATE TABLE property_admin (
    admin_id        INT AUTO_INCREMENT PRIMARY KEY,
    username        VARCHAR(50)  NOT NULL UNIQUE,
    password        VARCHAR(255) NOT NULL,
    name            VARCHAR(50)  NOT NULL,
    phone           VARCHAR(20)  NOT NULL,
    email           VARCHAR(100),
    created_at      DATETIME     DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 2. 车场管理员表（被 parking_record 表引用）
-- ============================================================
CREATE TABLE parking_manager (
    manager_id      INT AUTO_INCREMENT PRIMARY KEY,
    username        VARCHAR(50)  NOT NULL UNIQUE,
    password        VARCHAR(255) NOT NULL,
    name            VARCHAR(50)  NOT NULL,
    phone           VARCHAR(20)  NOT NULL,
    email           VARCHAR(100),
    created_at      DATETIME     DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 3. 业主表（被 vehicle 表引用）
-- ============================================================
CREATE TABLE owner (
    owner_id        INT AUTO_INCREMENT PRIMARY KEY,
    username        VARCHAR(50)  NOT NULL UNIQUE,
    password        VARCHAR(255) NOT NULL,
    name            VARCHAR(50)  NOT NULL,
    phone           VARCHAR(20)  NOT NULL,
    email           VARCHAR(100),
    building_no     VARCHAR(20),
    room_no         VARCHAR(20),
    created_at      DATETIME     DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 4. 临时用户表（被 vehicle 表和 monthly_card 表引用）
-- ============================================================
CREATE TABLE temp_user (
    user_id         INT AUTO_INCREMENT PRIMARY KEY,
    username        VARCHAR(50)  NOT NULL UNIQUE,
    password        VARCHAR(255) NOT NULL,
    name            VARCHAR(50)  NOT NULL,
    phone           VARCHAR(20)  NOT NULL,
    created_at      DATETIME     DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 5. 停车位表
-- ============================================================
CREATE TABLE parking_space (
    space_id        INT AUTO_INCREMENT PRIMARY KEY,
    space_number    VARCHAR(20)  NOT NULL UNIQUE,
    location        VARCHAR(100),
    space_type      ENUM('standard','large','small')
                    DEFAULT 'standard',
    status          ENUM('available','rented','maintenance')
                    DEFAULT 'available',
    created_at      DATETIME     DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 6. 车辆表（关联业主或临时用户）
-- ============================================================
CREATE TABLE vehicle (
    vehicle_id      INT AUTO_INCREMENT PRIMARY KEY,
    license_plate   VARCHAR(20)  NOT NULL UNIQUE,
    vehicle_type    VARCHAR(30),
    color           VARCHAR(20),
    owner_id        INT,
    user_id         INT,
    created_at      DATETIME     DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (owner_id) REFERENCES owner(owner_id)
        ON DELETE SET NULL,
    FOREIGN KEY (user_id)  REFERENCES temp_user(user_id)
        ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 7. 收费标准表（临时停车计费的核心配置表）
-- ============================================================
CREATE TABLE fee_rate (
    rate_id         INT AUTO_INCREMENT PRIMARY KEY,
    rate_name       VARCHAR(50)    NOT NULL,
    rate_per_hour   DECIMAL(10,2)  NOT NULL,
    max_daily_fee   DECIMAL(10,2)  NOT NULL,
    description     VARCHAR(200),
    updated_by      INT,
    updated_at      DATETIME       DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (updated_by) REFERENCES property_admin(admin_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- 8. 停车记录表（临时停车费用查询的核心表）
-- ============================================================
CREATE TABLE parking_record (
    record_id       INT AUTO_INCREMENT PRIMARY KEY,
    vehicle_id      INT           NOT NULL,
    license_plate   VARCHAR(20)   NOT NULL,
    space_id        INT           NOT NULL,
    entry_time      DATETIME      NOT NULL,
    exit_time       DATETIME,
    duration        INT,
    fee             DECIMAL(10,2),
    status          ENUM('parking','completed') DEFAULT 'parking',
    entry_operator  INT,
    exit_operator   INT,
    INDEX idx_license_plate (license_plate),
    INDEX idx_entry_time (entry_time),
    INDEX idx_status (status),
    INDEX idx_exit_time (exit_time),
    FOREIGN KEY (vehicle_id) REFERENCES vehicle(vehicle_id),
    FOREIGN KEY (space_id)   REFERENCES parking_space(space_id),
    FOREIGN KEY (entry_operator)
        REFERENCES parking_manager(manager_id),
    FOREIGN KEY (exit_operator)
        REFERENCES parking_manager(manager_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
