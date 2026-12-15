-- =============================================================================
-- ANALYSIS: CONSTRUCTOR ERA & POLE-TO-WIN CONVERSION
-- DESCRIPTION: Phân tích sức mạnh các đội đua và khả năng tận dụng lợi thế 
--              xuất phát đầu (Pole Position - Grid = 1) để chuyển hóa thành chiến thắng.
-- =============================================================================

SELECT
    c.name AS constructor_name,
    COUNT(r.resultid) AS total_race_entered,
    SUM(CASE WHEN r.positionorder = 1 THEN 1 ELSE 0 END) AS total_wins,

    -- Số lần giành Pole và đồng thời giành chiến thắng chung cuộc
    SUM(CASE WHEN r.grid = 1 AND r.positionorder = 1 THEN 1 ELSE 0 END) AS pole_to_win_conversions,

    -- Tỷ lệ chuyển đổi Pole sang chiến thắng (%)
    ROUND((SUM(CASE WHEN r.grid = 1 AND r.positionorder = 1 THEN 1 ELSE 0 END)::DECIMAL / NULLIF(SUM(CASE WHEN r.grid = 1 THEN 1 ELSE 0 END), 0)) * 100, 2) AS pole_to_win_conversions_rate
FROM results r
JOIN constructors c ON r.constructorid = c.constructorid
GROUP BY c.constructorid, c.name
HAVING SUM(CASE WHEN r.grid = 1 THEN 1 ELSE 0 END) >= 10
ORDER BY total_wins DESC
LIMIT 10; 