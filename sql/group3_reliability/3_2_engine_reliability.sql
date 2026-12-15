-- =============================================================================
-- ANALYSIS: ENGINE RELIABILITY OVER F1 ERAS (ENGINE-RELATED DNF RATE)
-- DESCRIPTION: Phân tích tỷ lệ bỏ cuộc do lỗi Động cơ/Hệ thống động lực (Power Unit)
--              qua 4 kỷ nguyên động cơ lớn của F1 từ năm 1950 đến nay.
--              Giúp chứng minh sự tiến hóa vượt bậc về công nghệ chế tạo động cơ.
-- =============================================================================

WITH race_era_classification AS (
    SELECT 
        res.resultid,
        res.constructorid,
        c.name AS constructor_name,
        r.year,
        -- Phân loại 4 kỷ nguyên động cơ lớn trong lịch sử F1
        CASE 
            WHEN r.year BETWEEN 1950 AND 1988 THEN '1. Classic/Early Turbo (1950-1988)'
            WHEN r.year BETWEEN 1989 AND 2005 THEN '2. Naturally Aspirated V10 (1989-2005)'
            WHEN r.year BETWEEN 2006 AND 2013 THEN '3. V8 Frozen Era (2006-2013)'
            ELSE '4. V6 Hybrid Power Unit (2014-Present)'
        END AS engine_era,
        s.status
    FROM results res
    JOIN races r ON res.raceid = r.raceid
    JOIN constructors c ON res.constructorid = c.constructorid
    JOIN status s ON res.statusid = s.statusid
),
engine_dnf_metrics AS (
    SELECT 
        engine_era,
        constructor_name,
        COUNT(*) AS total_starts,
        -- Đếm số lần bỏ cuộc do lỗi liên quan trực tiếp đến động cơ/hệ thống động lực
        SUM(CASE WHEN LOWER(status) IN ('engine', 'power_unit', 'power unit', 'turbo', 'exhaust', 'overheating') THEN 1 ELSE 0 END) AS engine_failures
    FROM race_era_classification
    GROUP BY engine_era, constructor_name
)
-- Tổng hợp và tính tỷ lệ lỗi động cơ theo kỷ nguyên cho các đội đua hàng đầu
SELECT 
    engine_era,
    constructor_name,
    total_starts,
    engine_failures,
    ROUND((engine_failures::DECIMAL / NULLIF(total_starts, 0)) * 100, 2) AS engine_failure_rate_percentage
FROM engine_dnf_metrics
-- Lọc các đội đua kỳ cựu và có tầm ảnh hưởng lớn nhất để số liệu mang tính đại diện cao
WHERE constructor_name IN ('Ferrari', 'McLaren', 'Williams', 'Red Bull', 'Renault', 'Mercedes')
ORDER BY engine_era ASC, engine_failure_rate_percentage DESC;