-- =============================================================================
-- PROJECT: F1 Insights & Prediction Engine (Data Warehouse Setup)
-- DESCRIPTION: Thiết lập cấu trúc Khóa chính (PK) và Khóa ngoại (FK) cho 14 bảng
-- =============================================================================

-- ==========================================
-- PHẦN 1: THIẾT LẬP KHÓA CHÍNH (PRIMARY KEYS)
-- ==========================================

-- 1.1 Khóa chính đơn cho các bảng danh mục (Dimension Tables)
ALTER TABLE circuits ADD PRIMARY KEY (circuitid);
ALTER TABLE constructors ADD PRIMARY KEY (constructorid);
ALTER TABLE drivers ADD PRIMARY KEY (driverid);
ALTER TABLE races ADD PRIMARY KEY (raceid);
ALTER TABLE status ADD PRIMARY KEY (statusid);
ALTER TABLE seasons ADD PRIMARY KEY (year);

-- 1.2 Khóa chính đơn cho các bảng thực tế/kết quả (Fact & Standings Tables)
ALTER TABLE results ADD PRIMARY KEY (resultid);
ALTER TABLE qualifying ADD PRIMARY KEY (qualifyid);
ALTER TABLE driver_standings ADD PRIMARY KEY (driverstandingsid);
ALTER TABLE constructor_standings ADD PRIMARY KEY (constructorstandingsid);
ALTER TABLE constructor_results ADD PRIMARY KEY (constructorresultsid);
ALTER TABLE sprint_results ADD PRIMARY KEY (resultid);

-- 1.3 Khóa chính phức hợp (Composite Primary Keys) cho các bảng đặc thù
-- (Một tay đua, tại một chặng, tại một vòng chạy/lần dừng pit là duy nhất)
ALTER TABLE pit_stops ADD PRIMARY KEY (raceid, driverid, stop);
ALTER TABLE lap_times ADD PRIMARY KEY (raceid, driverid, lap);


-- ==========================================
-- PHẦN 2: THIẾT LẬP KHÓA NGOẠI (FOREIGN KEYS)
-- ==========================================

-- 2.1 Liên kết bảng races (Chặng đua) -> circuits (Sân đua) & seasons (Mùa giải)
ALTER TABLE races 
    ADD CONSTRAINT fk_races_circuits FOREIGN KEY (circuitid) REFERENCES circuits(circuitid),
    ADD CONSTRAINT fk_races_seasons FOREIGN KEY (year) REFERENCES seasons(year);

-- 2.2 Liên kết bảng results (Kết quả chính) -> Các bảng danh mục
ALTER TABLE results 
    ADD CONSTRAINT fk_results_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_results_drivers FOREIGN KEY (driverid) REFERENCES drivers(driverid),
    ADD CONSTRAINT fk_results_constructors FOREIGN KEY (constructorid) REFERENCES constructors(constructorid),
    ADD CONSTRAINT fk_results_status FOREIGN KEY (statusid) REFERENCES status(statusid);

-- 2.3 Liên kết bảng qualifying (Kết quả phân hạng) -> Các bảng danh mục
ALTER TABLE qualifying 
    ADD CONSTRAINT fk_qualifying_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_qualifying_drivers FOREIGN KEY (driverid) REFERENCES drivers(driverid),
    ADD CONSTRAINT fk_qualifying_constructors FOREIGN KEY (constructorid) REFERENCES constructors(constructorid);

-- 2.4 Liên kết bảng pit_stops (Thay lốp) -> Chặng đua & Tay đua
ALTER TABLE pit_stops 
    ADD CONSTRAINT fk_pit_stops_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_pit_stops_drivers FOREIGN KEY (driverid) REFERENCES drivers(driverid);

-- 2.5 Liên kết bảng lap_times (Thời gian vòng chạy) -> Chặng đua & Tay đua
ALTER TABLE lap_times 
    ADD CONSTRAINT fk_lap_times_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_lap_times_drivers FOREIGN KEY (driverid) REFERENCES drivers(driverid);

-- 2.6 Liên kết bảng driver_standings (Xếp hạng tay đua) -> Chặng đua & Tay đua
ALTER TABLE driver_standings 
    ADD CONSTRAINT fk_dst_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_dst_drivers FOREIGN KEY (driverid) REFERENCES drivers(driverid);

-- 2.7 Liên kết bảng constructor_standings (Xếp hạng đội đua) -> Chặng đua & Đội đua
ALTER TABLE constructor_standings 
    ADD CONSTRAINT fk_cst_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_cst_constructors FOREIGN KEY (constructorid) REFERENCES constructors(constructorid);

-- 2.8 Liên kết bảng constructor_results (Điểm số đội đua) -> Chặng đua & Đội đua
ALTER TABLE constructor_results 
    ADD CONSTRAINT fk_cr_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_cr_constructors FOREIGN KEY (constructorid) REFERENCES constructors(constructorid);

-- 2.9 Liên kết bảng sprint_results (Kết quả đua tốc độ rút gọn) -> Các bảng danh mục
ALTER TABLE sprint_results 
    ADD CONSTRAINT fk_sr_races FOREIGN KEY (raceid) REFERENCES races(raceid),
    ADD CONSTRAINT fk_sr_drivers FOREIGN KEY (driverid) REFERENCES drivers(driverid),
    ADD CONSTRAINT fk_sr_constructors FOREIGN KEY (constructorid) REFERENCES constructors(constructorid),
    ADD CONSTRAINT fk_sr_status FOREIGN KEY (statusid) REFERENCES status(statusid);