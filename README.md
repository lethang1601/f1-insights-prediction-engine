# F1 Insights & Prediction Engine

## 1. Giới thiệu dự án

Dự án phân tích dữ liệu và xây dựng mô hình dự đoán kết quả giải đua Công thức 1 (Formula 1) dựa trên bộ dữ liệu lịch sử từ Kaggle (giai đoạn 1950 - 2024). Dự án được xây dựng theo quy trình End-to-End bao gồm các công đoạn: thiết lập hạ tầng cơ sở dữ liệu, xây dựng đường ống nạp dữ liệu tự động (ETL), phân tích dữ liệu chuyên sâu bằng SQL, trực quan hóa tương tác trên Tableau Public và huấn luyện mô hình Học máy dự đoán khả năng lọt vào Top 3 (Podium).

## 2. Công nghệ và Thư viện sử dụng

- Hệ điều hành và Môi trường: macOS, Conda (Python 3.10), VS Code
- Cơ sở dữ liệu và Hạ tầng: PostgreSQL 15 chạy qua Docker (OrbStack), DBeaver
- Trực quan hóa: Tableau Public
- Thư viện Python: `pandas`, `sqlalchemy`, `psycopg2-binary`, `watchdog`, `scikit-learn`, `ipykernel`

## 3. Kỹ thuật dữ liệu và Thiết kế cơ sở dữ liệu (Data Engineering)

- **Hạ tầng độc lập:** Khởi chạy PostgreSQL 15 trong container bằng `docker-compose.yml` để đảm bảo tính nhất quán và cô lập môi trường.
- **Đường ống ETL tự động (`scripts/etl_load_raw.py`):**
  - Theo dõi liên tục thư mục `data/raw/` bằng thư viện `watchdog` để tự động nạp file CSV mới vào PostgreSQL.
  - Chia lô đọc và nạp dữ liệu (`chunksize = 10000`) nhằm kiểm soát bộ nhớ RAM.
  - Chuẩn hóa bộ mã ký tự sang `utf-8-sig` để xử lý lỗi hiển thị ký tự đặc biệt (tiếng Tây Ban Nha, Bồ Đào Nha) và chuyển đổi ký tự `\N` thành giá trị `NULL` chuẩn của SQL.
- **Thiết kế lược đồ quan hệ (`sql/schema_setup.sql`):** Thiết lập đầy đủ Khóa chính (Primary Key), Khóa ngoại (Foreign Key) và Khóa chính phức hợp (Composite Key cho `pit_stops` và `lap_times`) để liên kết toàn bộ 14 bảng dữ liệu.

![ER Diagram](assets/erd.png)

## 4. Phân tích dữ liệu chuyên sâu bằng SQL (EDA)

Các câu lệnh truy vấn được phân nhóm theo chủ đề trong thư mục `sql/`, sử dụng các kỹ thuật như CTEs, Window Functions (`SUM() OVER`, `AVG() OVER`, `LAG`, `LEAD`), Self-Join và Conditional Aggregation:

- **Nhóm 1 - Phân tích thế lực thống trị (`sql/group1_dominance/`):**
  - Xếp hạng tay đua vĩ đại (GOAT): Lewis Hamilton dẫn đầu về tổng số chiến thắng (105 trận), trong khi Max Verstappen có tỷ lệ thắng chặng cao nhất trong Top 10 (30.14%).
  - Tỷ lệ chuyển đổi từ Pole sang Chiến thắng của đội đua: Red Bull đạt hiệu suất chuyển đổi cao nhất (62.14%).
  - Đối đầu đồng đội (Teammate Battle): Sử dụng Self-Join so sánh các tay đua cùng đội, đồng thời loại bỏ dữ liệu nhiễu từ chặng Indy 500 thập niên 1950. Juan Fangio (76.83%), Jim Clark (74.09%) và Max Verstappen (73.68%) dẫn đầu lịch sử.
  - Tiến trình điểm số mùa giải: Tính điểm cộng dồn qua từng chặng, phản ánh chính xác cả các sự kiện đặc biệt như chặng Belgian GP 2021 chỉ trao nửa điểm.
- **Nhóm 2 - Chiến thuật và Đường đua (`sql/group2_tactics/`):**
  - Ảnh hưởng của vị trí xuất phát tại từng sân đua và tốc độ xử lý trong làn pit (phân biệt giữa tổng thời gian đi qua làn pit và thời gian dừng thay lốp tĩnh).
  - Đánh giá chiến thuật pit-stop bằng trung bình động 3 vòng trước và 3 vòng sau khi vào pit (`pace_improvement_delta`), ghi nhận rõ tác động của cơn mưa tại vòng 51 chặng Monaco GP 2023.
  - Phân tích tác động của luật DRS (trước và sau năm 2011): DRS giúp giảm sự thống trị của vị trí Pole tại các sân như Barcelona (-22.86%), trong khi tỷ lệ này vẫn tăng ở nhiều sân khác nhờ độ tin cậy cơ khí của xe hiện đại.
- **Nhóm 3 - Độ tin cậy và Rủi ro (`sql/group3_reliability/`):**
  - Thống kê tỷ lệ bỏ cuộc (DNF) theo sân đua (Kyalami dẫn đầu với 41.90%).
  - Đánh giá tỷ lệ hỏng hóc động cơ qua 4 kỷ nguyên công nghệ lớn: giảm mạnh từ mức 18.61% (Renault kỷ nguyên Classic 1950-1988) xuống còn 1.75% (Mercedes kỷ nguyên V6 Hybrid 2014-nay).

## 5. Trực quan hóa dữ liệu (Tableau Public)

Sử dụng script `scripts/export_tableau_data.py` để trích xuất 6 tập dữ liệu sạch sang `data/processed/` và xây dựng 3 bảng điều khiển tương tác theo tông màu tối (Dark Mode) trên Tableau Public:

- Link Tableau Public: [Xem Interactive Dashboard tại đây](https://public.tableau.com/app/profile/thang.le3084/viz/f1_portfolio/Dashboard3)
- **Dashboard 1 (The Legends):** Tương quan giữa số chặng tham gia, tỷ lệ thắng và kết quả đối đầu đồng đội khi chọn từng tay đua.
- **Dashboard 2 (Team Battles):** Biểu đồ đường theo dõi tiến trình điểm số các đội đua qua từng mùa giải tùy chọn và biểu đồ phân kỳ tác động của luật DRS.
- **Dashboard 3 (Tech & Reliability):** Bản đồ phân tán đánh giá hiệu quả chiến thuật pit-stop theo từng chặng đua và ma trận nhiệt tỷ lệ lỗi động cơ qua các kỷ nguyên.

![Dashboard 1 - The Legends](assets/dashboard_1.png)
![Dashboard 2 - Team Battles](assets/dashboard_2.png)
![Dashboard 3 - Tech and Reliability](assets/dashboard_3.png)

## 6. Mô hình dự đoán Podium (Machine Learning)

Xây dựng mô hình phân loại nhị phân trong `notebooks/f1_podium_prediction.ipynb` nhằm dự đoán khả năng tay đua về đích trong Top 3 (`podium_finish`).

- **Thiết kế thuộc tính (Feature Engineering):** Tổng hợp 25,121 lượt xuất phát từ PostgreSQL bằng SQL Window Functions với khung trượt hướng về quá khứ (`ROWS BETWEEN ... AND 1 PRECEDING`) để tránh rò rỉ dữ liệu:
  - `starting_grid`: Vị trí xuất phát (trọng số học được: -0.2931)
  - `rolling_avg_points_last_5_races`: Điểm trung bình 5 chặng gần nhất (trọng số: +0.0790)
  - `cumulative_wins_before_race`: Tổng số trận thắng tích lũy trước chặng đua (trọng số: +0.0111)
- **Phân chia tập dữ liệu theo thời gian:**
  - Tập huấn luyện (1950 - 2021): 23,802 dòng
  - Tập kiểm thử (2022 - 2024): 1,319 dòng
- **Thuật toán và Kết quả đánh giá (Logistic Regression):**
  - Độ chính xác tổng thể (Accuracy): 89.54% (vượt mức cơ sở ngẫu nhiên 84.5%)
  - Nhóm Lên Podium (Class 1 - 204 mẫu thực tế): Precision = 0.65, Recall = 0.71, F1-score = 0.68
  - Nhóm Không lên Podium (Class 0 - 1,115 mẫu thực tế): Precision = 0.95, Recall = 0.93, F1-score = 0.94

## 7. Cấu trúc thư mục

```
f1_portfolio_project/
├── assets/                          # Hình ảnh minh họa ER Diagram và Dashboard
├── data/
│   ├── raw/                         # Dữ liệu CSV gốc từ Kaggle (không đưa lên Git)
│   └── processed/                   # 6 file CSV đã xử lý phục vụ Tableau
├── notebooks/
│   └── f1_podium_prediction.ipynb   # Notebook huấn luyện và đánh giá mô hình ML
├── scripts/
│   ├── etl_load_raw.py              # Script nạp dữ liệu tự động vào PostgreSQL
│   └── export_tableau_data.py       # Script trích xuất dữ liệu sạch cho Tableau
├── sql/
│   ├── schema_setup.sql             # Thiết lập PK, FK cho 14 bảng
│   ├── group1_dominance/            # Các truy vấn phân tích tay đua và đội đua
│   ├── group2_tactics/              # Các truy vấn chiến thuật pit-stop và DRS
│   └── group3_reliability/          # Các truy vấn rủi ro sân đua và lỗi động cơ
├── .gitignore
├── docker-compose.yml               # Cấu hình chạy PostgreSQL 15 trên Docker
├── requirements.txt                 # Danh sách thư viện Python cần thiết
└── README.md
```

## 8. Hướng dẫn cài đặt và vận hành

1. Tải mã nguồn dự án từ GitHub về máy:
   ```bash
   git clone https://github.com/lethang1601/f1-insights-prediction-engine.git
   cd f1_portfolio_project
   ```
2. Tải bộ dữ liệu F1 World Championship từ Kaggle và giải nén toàn bộ 14 file CSV vào thư mục `data/raw/`.
3. Khởi tạo môi trường ảo Conda và cài đặt các thư viện cần thiết:
   ```bash
   conda create -n f1_env python=3.10 -y
   conda activate f1_env
   pip install -r requirements.txt
   ```
4. Khởi chạy PostgreSQL container (đảm bảo OrbStack hoặc Docker đang chạy):
   ```bash
   docker-compose up -d
   ```
5. Chạy script nạp dữ liệu vào PostgreSQL (sau khi terminal báo hoàn thành nạp dữ liệu ban đầu, nhấn `Ctrl + C` để dừng chế độ giám sát thư mục):
   ```bash
   python scripts/etl_load_raw.py
   ```
6. Mở DBeaver kết nối tới database `f1_db` (host `localhost`, port `5432`, user `f1_admin`, password `f1_password`) và chạy toàn bộ file `sql/schema_setup.sql` để thiết lập Khóa chính và Khóa ngoại.
7. Chạy script trích xuất 6 bộ dữ liệu sạch phục vụ Tableau (tùy chọn):
   ```bash
   python scripts/export_tableau_data.py
   ```
8. Mở file `notebooks/f1_podium_prediction.ipynb` trong VS Code, chọn kernel `f1_env` và chạy toàn bộ các ô lệnh để huấn luyện và đánh giá mô hình dự đoán.