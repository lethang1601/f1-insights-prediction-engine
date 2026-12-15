-- =============================================================================
-- ANALYSIS: QUALIFYING INFLUENCE BY CIRCUIT
-- DESCRIPTION: Phân tích tầm quan trọng của ngày phân hạng (Qualifying) tại từng 
--              sân đua cụ thể. Sân đua nào có tỷ lệ giành chiến thắng từ vị trí Pole cao nhất?
-- =============================================================================

SELECT
    c.name AS circuit_name,
    c.location,
    c.country,

    -- Tổng số chặng đua được tổ chức tại sân đua này (có dữ liệu phân hạng)
    SUM(CASE WHEN res.grid = 1 THEN 1 ELSE 0 END) AS total_races_with_pole,

    -- Số lần tay đua xuất phát số 1 (Pole) giành chiến thắng chung cuộc
    SUM(CASE WHEN res.grid = 1 AND res.positionorder = 1 THEN 1 ELSE 0 END) AS pole_wins,

    -- Tỷ lệ chiến thắng từ vị trí Pole (%)
    ROUND((SUM(CASE WHEN res.grid = 1 AND res.positionorder = 1 THEN 1 ELSE 0 END)::DECIMAL / NULLIF(SUM(CASE WHEN res.grid = 1 THEN 1 ELSE 0 END),0)) * 100, 2) AS pole_victory_rate
FROM results res
JOIN races r ON res.raceid = r.raceid
JOIN circuits c ON r.circuitid = c.circuitid
GROUP BY c.circuitid, c.name, c.location, c.country
-- Chỉ lọc các sân đua đã tổ chức từ 20 chặng trở lên để kết quả phân tích có ý nghĩa thống kê
HAVING SUM(CASE WHEN res.grid = 1 THEN 1 ELSE 0 END) >= 20
ORDER BY pole_victory_rate DESC;