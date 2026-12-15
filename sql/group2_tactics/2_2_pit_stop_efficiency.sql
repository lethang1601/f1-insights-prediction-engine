-- =============================================================================
-- ANALYSIS: PIT STOP EFFICIENCY BY CONSTRUCTOR (HYBRID ERA: 2014 - PRESENT)
-- DESCRIPTION: Phân tích tốc độ dừng thay lốp (Pit Stop) trung bình của các đội đua
--              từ kỷ nguyên Hybrid (2014) đến nay để tìm ra đội đua có chiến thuật
--              và vận hành nhanh nhất.
-- =============================================================================

SELECT
    c.name AS constructor_name,
    COUNT(p.stop) AS total_pit_stops_recorded,

    -- Thời gian pit stop trung bình (đổi từ milliseconds sang giây)
    ROUND((AVG(p.milliseconds) / 1000.0), 3) AS avg_pit_stop_seconds,

    -- Thời gian pit stop nhanh nhất từng thực hiện (giây)
    ROUND((MIN(p.milliseconds) / 1000.0), 3) AS fastest_pit_stop_seconds,

    -- Thời gian pit stop chậm nhất (giây)
    ROUND((MAX(p.milliseconds) / 1000.0), 3) AS slowest_pit_stop_seconds
FROM pit_stops p
JOIN races ra ON p.raceid = ra.raceid

-- Nối với results thông qua tổ hợp (raceid, driverid) để biết tay đua đó thuộc đội nào ở chặng đó
JOIN results res ON p.raceid = res.raceid AND p.driverid = res.driverid
JOIN constructors c ON res.constructorid = c.constructorid

-- Giới hạn ở kỷ nguyên Hybrid từ năm 2014 trở đi để số liệu mang tính thời đại
-- LOẠI BỎ NGOẠI LỆ (Outliers): Một số cú dừng bị lỗi nặng khiến xe phải đỗ trong pit > 50 giây 
-- hoặc bỏ cuộc ngay tại pit. Nếu giữ lại sẽ làm lệch hoàn toàn giá trị trung bình (AVG).
WHERE ra.year >= 2014 AND p.milliseconds < 50000
GROUP BY c.constructorid, c.name

-- Chỉ lấy các đội đua thực hiện trên 100 lần pit stop để đảm bảo tính mẫu
HAVING COUNT(p.stop) >= 100
ORDER BY avg_pit_stop_seconds ASC;