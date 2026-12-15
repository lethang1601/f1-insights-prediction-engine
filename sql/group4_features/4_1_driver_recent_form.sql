-- =============================================================================
-- ANALYSIS: DRIVER RECENT FORM & CUMULATIVE EXPERIENCE (FOR ML PREDICTION)
-- DESCRIPTION: Tạo ra các thuộc tính (Features) phục vụ cho mô hình Machine Learning:
--              1. Điểm trung bình trong 5 chặng gần nhất trước ngày đua (Phong độ).
--              2. Tổng số trận thắng tích lũy trong sự nghiệp trước ngày đua (Kinh nghiệm).
-- =============================================================================

WITH driver_chronology AS (
    SELECT
        res.driverid,
        d.forename || ' ' || d.surname AS driver_name,
        r.raceid,
        r.year,
        r.name AS race_name,
        r.date,
        res.points AS current_race_points,

        -- Target variable sau này cho ML: Có thắng ở chặng hiện tại không?
        CASE WHEN res.positionorder = 1 THEN 1 ELSE 0 END AS won_current_race,

        -- 1. SỐ TRẬN THẮNG TÍCH LŨY TRƯỚC TRẬN ĐẤU NÀY
        -- Dùng ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING để tránh rò rỉ dữ liệu (Data Leakage)
        COALESCE(
            SUM(CASE WHEN res.positionorder = 1 THEN 1 ELSE 0 END) OVER (
                PARTITION BY res.driverid
                ORDER BY r.date, r.round
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0
        ) AS cumulative_wins_before_race,

        -- 2. ĐIỂM TRUNG BÌNH TRONG 5 CHẬNG GẦN NHẤT TRƯỚC TRẬN ĐẤU NÀY
        -- ROWS BETWEEN 5 PRECEDING AND 1 PRECEDING giúp mô phỏng đúng thực tế (chỉ lấy dữ liệu quá khứ)
        COALESCE(AVG(res.points) OVER (
            PARTITION BY res.driverid
            ORDER BY r.date, r.round
            ROWS BETWEEN 5 PRECEDING AND 1 PRECEDING), 0
        ) AS rolling_avg_points_last_5_races
    FROM results res
    JOIN races r ON res.raceid = r.raceid
    JOIN drivers d ON res.driverid = d.driverid
)
SELECT * 
FROM driver_chronology
-- Lọc thử huyền thoại Lewis Hamilton (driverid = 1) để kiểm tra logic dòng chảy thời gian
WHERE driverid = 1
ORDER BY date DESC
LIMIT 15;