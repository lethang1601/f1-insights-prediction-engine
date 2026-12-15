-- =============================================================================
-- ANALYSIS: CIRCUIT FAILURE & RETIREMENT (DNF) RATE
-- DESCRIPTION: Phân tích tỷ lệ bỏ cuộc (DNF - Did Not Finish) tại các sân đua.
--              Sân đua nào có tỷ lệ rủi ro cao nhất cho các tay đua?
-- =============================================================================

SELECT
    c.name AS circuit_name,
    c.location,
    c.country,

    -- Tổng số lượt xe xuất phát tại sân đua này trong lịch sử
    COUNT(res.resultid) AS total_starts,

    -- Số lần xe phải bỏ cuộc (DNF)
    SUM(CASE WHEN res.positiontext = 'R' THEN 1 ELSE 0 END) AS total_dnfs,

    -- Tỷ lệ DNF
    ROUND((SUM(CASE WHEN res.positiontext = 'R' THEN 1 ELSE 0 END)::DECIMAL / COUNT(res.resultid)) * 100, 2) AS dnf_rate_percentage
FROM results res
JOIN races r ON res.raceid = r.raceid
JOIN circuits c ON r.circuitid = c.circuitid
GROUP BY c.circuitid, c.name, c.location, c.country

-- Chỉ lọc các sân đua lớn đã tổ chức nhiều trận để số liệu khách quan
HAVING COUNT(res.resultid) >= 500
ORDER BY dnf_rate_percentage DESC;