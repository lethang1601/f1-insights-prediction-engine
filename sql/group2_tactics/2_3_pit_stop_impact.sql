-- =============================================================================
-- ANALYSIS: PIT STOP STRATEGY IMPACT (3-LAP AVERAGE STINT TRANSITION)
-- DESCRIPTION: So sánh hiệu suất lốp bằng cách lấy trung bình cộng 3 vòng trước pit (L-3, L-2, L-1)
--              với trung bình cộng 3 vòng sau pit (L+1, L+2, L+3).
--              Phương pháp này giúp triệt tiêu sai số do lốp lạnh (tire warm-up) và kẹt xe (traffic).
-- =============================================================================

WITH lap_pace_windows AS (
    -- Bước 1: Tính toán trung bình cộng 3 vòng trước và 3 vòng sau bằng Window Framing
    SELECT 
        raceid,
        driverid,
        lap,
        milliseconds AS current_lap_ms,
        
        -- Trung bình cộng 3 vòng TRƯỚC khi vào pit (L-3, L-2, L-1)
        AVG(milliseconds) OVER (
            PARTITION BY raceid, driverid 
            ORDER BY lap 
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS avg_pre_pit_3_laps_ms,
        
        -- Trung bình cộng 3 vòng SAU khi ra pit (L+1, L+2, L+3)
        AVG(milliseconds) OVER (
            PARTITION BY raceid, driverid 
            ORDER BY lap 
            ROWS BETWEEN 1 FOLLOWING AND 3 FOLLOWING
        ) AS avg_post_pit_3_laps_ms
    FROM lap_times
)
-- Bước 2: Nối với bảng pit_stops để phân tích tại thời điểm dừng pit
SELECT 
    r.year,
    r.name AS race_name,
    d.forename || ' ' || d.surname AS driver_name,
    p.lap AS pit_stop_lap,
    p.stop AS stop_number,
    
    -- Quy đổi kết quả sang giây
    ROUND(l.avg_pre_pit_3_laps_ms / 1000.0, 3) AS avg_pre_pit_3_laps_seconds,
    ROUND(p.milliseconds / 1000.0, 3) AS pit_lane_duration_seconds,
    ROUND(l.current_lap_ms / 1000.0, 3) AS pit_lap_total_seconds,
    ROUND(l.avg_post_pit_3_laps_ms / 1000.0, 3) AS avg_post_pit_3_laps_seconds,
    
    -- PACE DELTA: Chỉ số cải thiện tốc độ thực tế sau khi thay lốp (giây)
    -- (Điểm cũ - Điểm mới: Nếu ra số dương nghĩa là lốp mới giúp chạy nhanh hơn bao nhiêu giây/vòng)
    ROUND((l.avg_pre_pit_3_laps_ms - l.avg_post_pit_3_laps_ms) / 1000.0, 3) AS pace_improvement_delta
FROM pit_stops p
JOIN lap_pace_windows l ON p.raceid = l.raceid 
                       AND p.driverid = l.driverid 
                       AND p.lap = l.lap
JOIN races r ON p.raceid = r.raceid
JOIN drivers d ON p.driverid = d.driverid
WHERE r.year = 2023 
  AND r.name LIKE '%Monaco%'
ORDER BY pit_stop_lap ASC, stop_number ASC
LIMIT 15;