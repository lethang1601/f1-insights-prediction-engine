-- =============================================================================
-- ANALYSIS: CONSTRUCTOR CHAMPIONSHIP PROGRESSION (RUNNING TOTAL POINTS)
-- DESCRIPTION: Tính toán điểm số tích lũy qua từng chặng (Running Total) của các
--              đội đua trong một mùa giải cụ thể.
--              Dữ liệu này dùng để vẽ biểu đồ đường (Line Chart) thể hiện cuộc đua vô địch.
-- =============================================================================

WITH constructor_race_points AS (
    -- Bước 1: Gom nhóm và tính tổng điểm của các tay đua thuộc cùng đội trong từng chặng
    SELECT
        r.year,
        r.round,
        r.name AS race_name,
        c.name AS constructor_name,
        c.constructorid,
        SUM(res.points) AS points_in_race
    FROM results res
    JOIN races r ON res.raceid = r.raceid
    JOIN constructors c ON res.constructorid = c.constructorid
    GROUP BY r.year, r.round, r.name, c.constructorid, c.name
)
-- Bước 2: Sử dụng Window Function PARTITION BY để tính điểm tích lũy cộng dồn (Running Total)
SELECT
    year,
    round,
    race_name,
    constructor_name,
    points_in_race,
    SUM(points_in_race) OVER(PARTITION BY constructorid, year ORDER BY round ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_points
FROM constructor_race_points
-- Lọc thử mùa giải 2021 (Mùa giải kịch tính nhất lịch sử giữa Mercedes và Red Bull) để kiểm tra tính logic
WHERE year = 2021 AND constructor_name IN ('Mercedes', 'Red Bull')
ORDER BY round ASC, cumulative_points DESC;