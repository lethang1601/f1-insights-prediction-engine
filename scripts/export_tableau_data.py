import pandas as pd
from sqlalchemy import create_engine
import os

def export_tableau_datasets():
    # 1. Cấu hình kết nối PostgreSQL
    db_url = "postgresql://f1_admin:f1_password@localhost:5432/f1_db"
    engine = create_engine(db_url)

    # Tạo thư mục chứa dữ liệu sạch nếu chưa tồn tại
    os.makedirs('data/processed', exist_ok=True)

    # 2. Định nghĩa các câu lệnh SQL tối ưu hoá cho Tableau (Loại bỏ filter cứng để Tableau filter động)
    queries = {
        # Dataset 1: Danh sách các tay đua vĩ đại (GOAT Drivers)
        "tableau_drivers_goat": """
            SELECT 
                d.forename || ' ' || d.surname AS driver_name,
                COUNT(r.resultid) AS total_races_entered,
                SUM(CASE WHEN r.positionorder = 1 THEN 1 ELSE 0 END) AS total_wins,
                SUM(CASE WHEN r.positionorder <= 3 THEN 1 ELSE 0 END) AS total_podiums,
                ROUND((SUM(CASE WHEN r.positionorder = 1 THEN 1 ELSE 0 END)::DECIMAL / COUNT(r.resultid)) * 100, 2) AS win_rate_percentage,
                ROUND((SUM(CASE WHEN r.positionorder <= 3 THEN 1 ELSE 0 END)::DECIMAL / COUNT(r.resultid)) * 100, 2) AS podium_rate_percentage
            FROM results r
            JOIN drivers d ON r.driverid = d.driverid
            GROUP BY d.driverid, d.forename, d.surname
            HAVING COUNT(r.resultid) >= 20; -- Chỉ lấy các tay đua đua trên 20 chặng để dữ liệu Tableau không quá loãng
        """,
        
        # Dataset 2: Trận chiến đồng đội (Teammate H2H)
        "tableau_teammate_battle": """
            WITH teammate_pairs AS (
                SELECT 
                    r1.raceid,
                    r1.driverid AS driver_id,
                    d1.forename || ' ' || d1.surname AS driver_name,
                    r1.positionorder AS driver_position,
                    r2.driverid AS teammate_id,
                    d2.forename || ' ' || d2.surname AS teammate_name,
                    r2.positionorder AS teammate_position
                FROM results r1
                JOIN results r2 ON r1.raceid = r2.raceid AND r1.constructorid = r2.constructorid AND r1.driverid <> r2.driverid
                JOIN drivers d1 ON r1.driverid = d1.driverid
                JOIN drivers d2 ON r2.driverid = d2.driverid
                JOIN races r ON r1.raceid = r.raceid
                JOIN circuits c ON r.circuitid = c.circuitid
                WHERE c.circuitref <> 'indianapolis'
            ),
            head_to_head_summary AS (
                SELECT 
                    driver_id,
                    driver_name,
                    COUNT(*) AS total_races_with_teammates,
                    SUM(CASE WHEN driver_position < teammate_position THEN 1 ELSE 0 END) AS finished_ahead_of_teammate,
                    SUM(CASE WHEN driver_position > teammate_position THEN 1 ELSE 0 END) AS finished_behind_teammate
                FROM teammate_pairs
                GROUP BY driver_id, driver_name
            )
            SELECT 
                driver_name,
                total_races_with_teammates,
                finished_ahead_of_teammate,
                finished_behind_teammate,
                ROUND((finished_ahead_of_teammate::DECIMAL / NULLIF(total_races_with_teammates, 0)) * 100, 2) AS teammate_win_rate
            FROM head_to_head_summary
            WHERE total_races_with_teammates >= 50; -- Giảm xuống 50 chặng để Tableau có bộ lọc phong phú hơn
        """,
        
        # Dataset 3: Biến động điểm số của Đội đua (Championship Progression)
        "tableau_constructor_progression": """
            WITH constructor_race_points AS (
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
            SELECT 
                year,
                round,
                race_name,
                constructor_name,
                points_in_race,
                SUM(points_in_race) OVER (
                    PARTITION BY constructorid, year 
                    ORDER BY round
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ) AS cumulative_points
            FROM constructor_race_points; -- Bỏ bộ lọc năm 2021 để người dùng Tableau tự chọn Năm đua bất kỳ!
        """,
        
        # Dataset 4: Phân tích chiến thuật Pit-stop (In-lap vs Out-lap 3-Lap Average)
        "tableau_pit_stop_impact": """
            WITH lap_pace_windows AS (
                SELECT 
                    raceid,
                    driverid,
                    lap,
                    milliseconds AS current_lap_ms,
                    AVG(milliseconds) OVER (PARTITION BY raceid, driverid ORDER BY lap ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING) AS avg_pre_pit_3_laps_ms,
                    AVG(milliseconds) OVER (PARTITION BY raceid, driverid ORDER BY lap ROWS BETWEEN 1 FOLLOWING AND 3 FOLLOWING) AS avg_post_pit_3_laps_ms
                FROM lap_times
            )
            SELECT 
                r.year,
                r.name AS race_name,
                d.forename || ' ' || d.surname AS driver_name,
                p.lap AS pit_stop_lap,
                p.stop AS stop_number,
                ROUND(l.avg_pre_pit_3_laps_ms / 1000.0, 3) AS avg_pre_pit_3_laps_seconds,
                ROUND(p.milliseconds / 1000.0, 3) AS pit_lane_duration_seconds,
                ROUND(l.current_lap_ms / 1000.0, 3) AS pit_lap_total_seconds,
                ROUND(l.avg_post_pit_3_laps_ms / 1000.0, 3) AS avg_post_pit_3_laps_seconds,
                ROUND((l.avg_pre_pit_3_laps_ms - l.avg_post_pit_3_laps_ms) / 1000.0, 3) AS pace_improvement_delta
            FROM pit_stops p
            JOIN lap_pace_windows l ON p.raceid = l.raceid AND p.driverid = l.driverid AND p.lap = l.lap
            JOIN races r ON p.raceid = r.raceid
            JOIN drivers d ON p.driverid = d.driverid; -- Bỏ bộ lọc Monaco GP 2023 để người dùng Tableau tự chọn Chặng đua!
        """,
        
        # Dataset 5: Ảnh hưởng của luật DRS đến tỷ lệ chuyển đổi Pole-to-Win
        "tableau_drs_impact": """
            WITH circuit_era_stats AS (
                SELECT 
                    c.name AS circuit_name,
                    CASE WHEN r.year < 2011 THEN 'pre_drs' ELSE 'post_drs' END AS era,
                    SUM(CASE WHEN res.grid = 1 THEN 1 ELSE 0 END) AS total_poles,
                    SUM(CASE WHEN res.grid = 1 AND res.positionorder = 1 THEN 1 ELSE 0 END) AS pole_wins
                FROM results res
                JOIN races r ON res.raceid = r.raceid
                JOIN circuits c ON r.circuitid = c.circuitid
                GROUP BY c.name, CASE WHEN r.year < 2011 THEN 'pre_drs' ELSE 'post_drs' END
            )
            SELECT 
                circuit_name,
                SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END) AS pre_drs_poles,
                SUM(CASE WHEN era = 'pre_drs' THEN pole_wins ELSE 0 END) AS pre_drs_wins,
                ROUND((SUM(CASE WHEN era = 'pre_drs' THEN pole_wins ELSE 0 END)::DECIMAL / NULLIF(SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END), 0)) * 100, 2) AS pre_drs_conversion_rate,
                SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END) AS post_drs_poles,
                SUM(CASE WHEN era = 'post_drs' THEN pole_wins ELSE 0 END) AS post_drs_wins,
                ROUND((SUM(CASE WHEN era = 'post_drs' THEN pole_wins ELSE 0 END)::DECIMAL / NULLIF(SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END), 0)) * 100, 2) AS post_drs_conversion_rate,
                ROUND(
                    (SUM(CASE WHEN era = 'post_drs' THEN pole_wins ELSE 0 END)::DECIMAL / NULLIF(SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END), 0)) * 100 - 
                    (SUM(CASE WHEN era = 'pre_drs' THEN pole_wins ELSE 0 END)::DECIMAL / NULLIF(SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END), 0)) * 100,
                    2
                ) AS rate_change_delta
            FROM circuit_era_stats
            GROUP BY circuit_name
            HAVING SUM(CASE WHEN era = 'pre_drs' THEN total_poles ELSE 0 END) >= 5 -- Hạ xuống 5 chặng để có thêm sân đua
               AND SUM(CASE WHEN era = 'post_drs' THEN total_poles ELSE 0 END) >= 5;
        """,
        
        # Dataset 6: Độ tin cậy động cơ qua các kỷ nguyên
        "tableau_engine_reliability": """
            WITH race_era_classification AS (
                SELECT 
                    res.resultid,
                    res.constructorid,
                    c.name AS constructor_name,
                    r.year,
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
                    SUM(CASE WHEN LOWER(status) IN ('engine', 'power unit', 'power_unit', 'turbo', 'exhaust', 'overheating') THEN 1 ELSE 0 END) AS engine_failures
                FROM race_era_classification
                GROUP BY engine_era, constructor_name
            )
            SELECT 
                engine_era,
                constructor_name,
                total_starts,
                engine_failures,
                ROUND((engine_failures::DECIMAL / NULLIF(total_starts, 0)) * 100, 2) AS engine_failure_rate_percentage
            FROM engine_dnf_metrics
            WHERE constructor_name IN ('Ferrari', 'McLaren', 'Williams', 'Red Bull', 'Renault', 'Mercedes', 'Sauber', 'Lotus F1', 'Toro Rosso', 'Haas F1 Team'); -- Mở rộng danh sách đội đua
        """
    }

    print("🚀 Bắt đầu tự động kết xuất dữ liệu sang CSV phục vụ Tableau...")
    for filename, sql_query in queries.items():
        try:
            print(f"⏳ Đang xử lý: {filename}...")
            # Đọc dữ liệu từ SQL bằng Pandas
            df = pd.read_sql(sql_query, engine)

            # Lưu thành file CSV sạch trong thư mục data/processed/
            output_path = f"data/processed/{filename}.csv"
            df.to_csv(output_path, index=False)
            print(f"✅ Đã xuất thành công: {output_path} ({len(df)} dòng)")
        except Exception as e:
            print(f"❌ Lỗi khi xuất {filename}: {e}")
    print("\n🎉 Hoàn thành! Toàn bộ 6 bộ dữ liệu vàng đã nằm sẵn sàng trong 'data/processed/' để kết nối vào Tableau.")

if __name__ == "__main__":
    export_tableau_datasets()