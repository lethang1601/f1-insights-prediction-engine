-- =============================================================================
-- ANALYSIS: DRIVER VS TEAMMATE HEAD-TO-HEAD (LIFETIME DOMINANCE)
-- DESCRIPTION: So sánh kết quả về đích giữa các tay đua và đồng đội của họ 
--              (những người lái cùng một chiếc xe của cùng một đội trong cùng một chặng).
--              Đây là thước đo chuẩn xác nhất để đánh giá trình độ thực tế của tay đua.
-- =============================================================================

WITH teammate_pairs AS (
    -- Bước 1: Tìm ra các cặp đồng đội cùng đội đua trong từng chặng cụ thể
    SELECT 
        r1.raceid,
        r1.driverid AS driver_id,
        d1.forename || ' ' || d1.surname AS driver_name,
        r1.positionorder AS driver_position,
        
        r2.driverid AS teammate_id,
        d2.forename || ' ' || d2.surname AS teammate_name,
        r2.positionorder AS teammate_position
    FROM results r1
    -- SELF-JOIN: Nối bảng results (r1) với chính nó (r2) để tìm đồng đội cùng chặng, cùng đội
    JOIN results r2 ON r1.raceid = r2.raceid 
                   AND r1.constructorid = r2.constructorid 
                   -- Điều kiện này đảm bảo không tự so sánh một người với chính họ
                   AND r1.driverid <> r2.driverid
    JOIN drivers d1 ON r1.driverid = d1.driverid
    JOIN drivers d2 ON r2.driverid = d2.driverid
    -- JOIN thêm bảng races và circuits để lọc chặng đua
    JOIN races r ON r1.raceid = r.raceid
    JOIN circuits c ON r.circuitid = c.circuitid
    -- LOẠI BỎ các chặng đua tại trường đua Indianapolis
    WHERE c.circuitref <> 'indianapolis'
),
head_to_head_summary AS (
    -- Bước 2: Thống kê tổng số trận đối đầu và kết quả thắng/thua
    SELECT 
        driver_id,
        driver_name,
        -- Tổng số lần đối đầu với đồng đội
        COUNT(*) AS total_races_with_teammates,
        
        -- Số lần về đích TRƯỚC đồng đội (vị trí nhỏ hơn là tốt hơn)
        SUM(CASE WHEN driver_position < teammate_position THEN 1 ELSE 0 END) AS finished_ahead_of_teammate,
        
        -- Số lần về đích SAU đồng đội
        SUM(CASE WHEN driver_position > teammate_position THEN 1 ELSE 0 END) AS finished_behind_teammate
    FROM teammate_pairs
    GROUP BY driver_id, driver_name
)
-- Bước 3: Tính tỷ lệ chiến thắng và sắp xếp kết quả
SELECT 
    driver_name,
    total_races_with_teammates,
    finished_ahead_of_teammate,
    finished_behind_teammate,
    -- Tỷ lệ chiến thắng đồng đội (%)
    ROUND(
        (finished_ahead_of_teammate::DECIMAL / NULLIF(total_races_with_teammates, 0)) * 100, 
        2
    ) AS teammate_win_rate
FROM head_to_head_summary
-- Lọc: Chỉ lấy các tay đua đã đối đầu với đồng đội ít nhất 80 chặng để đảm bảo tính ổn định dài hạn
WHERE total_races_with_teammates >= 80
ORDER BY teammate_win_rate DESC
LIMIT 15;