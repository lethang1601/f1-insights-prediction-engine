-- =============================================================================
-- ANALYSIS: THE GOAT (Greatest of All Time) - Driver Dominance Analysis
-- DESCRIPTION: Phân tích các tay đua xuất sắc nhất lịch sử dựa trên số trận thắng,
--              số lần lên bục Podium (Top 3) và tỷ lệ thắng chặng (Win Rate).
-- =============================================================================

SELECT 
    d.forename || ' ' || d.surname AS driver_name,
    COUNT(r.resultid) AS total_race_entered,
    SUM(CASE WHEN r.positionorder = 1 THEN 1 ELSE 0 END) AS total_wins,
    SUM(CASE WHEN r.positionorder <= 3 THEN 1 ELSE 0 END) AS total_podiums,

    -- Tính tỷ lệ chiến thắng
    ROUND(SUM(CASE WHEN r.positionorder = 1 THEN 1 ELSE 0 END)::DECIMAL / COUNT(r.resultid) * 100, 2) AS win_rate_percentage,
    
    -- Tính tỷ lệ Podium
    ROUND(SUM(CASE WHEN r.positionorder <= 3 THEN 1 ELSE 0 END)::DECIMAL / COUNT(r.resultid) * 100, 2) AS podium_rate_percentage
FROM results r
JOIN drivers d ON r.driverid = d.driverid
GROUP BY d.driverid, d.forename, d.surname

-- Lọc: Chỉ giữ những tay đua đã tham gia ít nhất 50 chặng đua để đảm bảo tính công bằng
HAVING COUNT(r.resultid) >= 50
ORDER BY total_wins DESC
LIMIT 10;