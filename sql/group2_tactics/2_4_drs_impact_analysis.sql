-- =============================================================================
-- ANALYSIS: DRS RULE IMPACT ON POLE-TO-WIN CONVERSION BY CIRCUIT (PIVOT)
-- DESCRIPTION: So sánh tỷ lệ chuyển đổi từ Pole Position sang Chiến thắng của từng
--              sân đua giữa 2 kỷ nguyên: Trước DRS (1950-2010) và Sau khi có DRS (2011-Nay).
--              Giúp chứng minh luật DRS có thực sự giúp việc vượt mặt dễ hơn và giảm
--              sự thống trị của vị trí xuất phát đầu (Pole Position) hay không.
-- =============================================================================

WITH circuit_era_stats AS (
    -- Bước 1: Chia dữ liệu làm 2 kỷ nguyên và tính toán số liệu thô cho từng sân đua
    SELECT 
        c.name AS circuit_name,
        CASE 
            WHEN r.year < 2011 THEN 'pre_drs'
            ELSE 'post_drs'
        END AS era,
        SUM(CASE WHEN res.grid = 1 THEN 1 ELSE 0 END) AS total_poles,
        SUM(CASE WHEN res.grid = 1 AND res.positionorder = 1 THEN 1 ELSE 0 END) AS pole_wins
    FROM results res
    JOIN races r ON res.raceid = r.raceid
    JOIN circuits c ON r.circuitid = c.circuitid
    GROUP BY c.name, 
             CASE WHEN r.year < 2011 THEN 'pre_drs' ELSE 'post_drs' END
)
-- Bước 2: Dùng kỹ thuật Conditional Aggregation để xoay bảng (Pivot) đưa 2 kỷ nguyên lên song song
SELECT 
    circuit_name,
    
    -- Kỷ nguyên Trước DRS (1950 - 2010)
    SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END) AS pre_drs_poles,
    SUM(CASE WHEN era = 'pre_drs' THEN pole_wins ELSE 0 END) AS pre_drs_wins,
    ROUND(
        (SUM(CASE WHEN era = 'pre_drs' THEN pole_wins ELSE 0 END)::DECIMAL / 
         NULLIF(SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END), 0)) * 100, 
        2
    ) AS pre_drs_conversion_rate,
    
    -- Kỷ nguyên Sau khi có DRS (2011 - Nay)
    SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END) AS post_drs_poles,
    SUM(CASE WHEN era = 'post_drs' THEN pole_wins ELSE 0 END) AS post_drs_wins,
    ROUND(
        (SUM(CASE WHEN era = 'post_drs' THEN pole_wins ELSE 0 END)::DECIMAL / 
         NULLIF(SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END), 0)) * 100, 
        2
    ) AS post_drs_conversion_rate,
    
    -- DELTA CHANGE: Sự thay đổi tỷ lệ (%) sau khi có luật DRS 
    -- (Nếu ra số âm nghĩa là có DRS thì tỷ lệ thắng từ Pole giảm xuống -> Vượt mặt dễ hơn)
    ROUND(
        (SUM(CASE WHEN era = 'post_drs' THEN pole_wins ELSE 0 END)::DECIMAL / 
         NULLIF(SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END), 0)) * 100 - 
        (SUM(CASE WHEN era = 'pre_drs' THEN pole_wins ELSE 0 END)::DECIMAL / 
         NULLIF(SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END), 0)) * 100,
        2
    ) AS rate_change_delta
FROM circuit_era_stats
GROUP BY circuit_name
-- LỌC NGHIÊM NGẶT: Chỉ chọn các sân đua kỳ cựu đã tổ chức ít nhất 10 chặng ở CẢ HAI KỶ NGUYÊN
-- Điều này giúp loại bỏ các sân đua mới xuất hiện hoặc đã bị khai tử từ lâu
HAVING SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END) >= 10
   AND SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END) >= 10
-- Sắp xếp theo Delta giảm dần từ âm nhiều nhất đến dương
ORDER BY rate_change_delta ASC;