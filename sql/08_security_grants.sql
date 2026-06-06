       TO 'park_mgr'@'localhost';
   GRANT SELECT, INSERT, UPDATE ON parking_management.vehicle
       TO 'park_mgr'@'localhost';
   GRANT SELECT ON parking_management.parking_space TO 'park_mgr'@'localhost';
   GRANT SELECT ON parking_management.fee_rate TO 'park_mgr'@'localhost';
   GRANT SELECT ON parking_management.notification TO 'park_mgr'@'localhost';
   -- 仅授予存储过程的执行权限（不直接给表写权限）
   GRANT EXECUTE ON PROCEDURE parking_management.CalculateAndChargeParkingFee
       TO 'park_mgr'@'localhost';

   -- 创建APP端用户
   CREATE USER 'app_user'@'%' IDENTIFIED BY 'App_Us3r_P@ss_2026!';
   GRANT SELECT ON parking_management.v_temp_parking_fee_detail
       TO 'app_user'@'%';
   GRANT SELECT ON parking_management.notification TO 'app_user'@'%';
   GRANT SELECT ON parking_management.monthly_card TO 'app_user'@'%';

3. SQL注入防护
   - 后端程序全部采用参数化查询（Prepared Statements），绝不拼接SQL字符串
   - 对用户输入进行严格验证和转义
   - 数据库层面设置sql_mode包含STRICT_TRANS_TABLES和NO_AUTO_CREATE_USER
   - 示例（Python/Flask后端）：
     cursor.execute(
         "SELECT * FROM parking_record WHERE license_plate = %s",
         (license_plate,)  # 参数化，安全
     )

4. 视图隔离
   - 使用视图（如v_temp_parking_fee_detail、v_daily_revenue_report）对
     敏感数据进行封装，APP端用户只能通过视图访问数据，无法直接操作基表
   - 视图行级过滤：在视图中通过WHERE子句限制用户只能查看自己的数据

5. 数据加密
   - 传输层加密：启用MySQL SSL/TLS，强制所有客户端使用加密连接
   - 存储层加密：对敏感字段（如password）进行哈希加密
   - 如果存储身份证号等极度敏感信息，考虑使用AES_ENCRYPT()函数

6. 审计日志
