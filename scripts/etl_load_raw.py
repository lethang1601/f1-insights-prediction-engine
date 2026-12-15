import pandas as pd
import os
import time
import logging
from sqlalchemy import create_engine
from watchdog.observers import Observer
from watchdog.events import FileSystemEventHandler

# --- CẤU HÌNH LOGGING ---
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[logging.FileHandler("scripts/etl_process.log"), logging.StreamHandler()]
)

class F1DataHandler(FileSystemEventHandler):
    def __init__(self, engine, chunk_size=10000):
        self.engine = engine
        self.chunk_size = chunk_size  # Quy định số dòng nạp mỗi lần để bảo vệ RAM

    def process_file(self, file_path):
        if not file_path.endswith('.csv'):
            return
            
        table_name = os.path.basename(file_path).replace('.csv', '')
        logging.info(f"🔄 Đang xử lý file: {table_name} theo từng lô {self.chunk_size} dòng...")
        
        start_time = time.time()
        first_chunk = True
        total_rows = 0
        
        try:
            # 1. Sử dụng chunksize để không load toàn bộ file vào RAM cùng lúc
            # 2. Sử dụng na_values để tự động chuyển '\N' thành NaN (giá trị rỗng thực sự)
            chunks = pd.read_csv(
                file_path, 
                encoding='utf-8-sig', 
                chunksize=self.chunk_size, 
                na_values=['\\N', r'\N', 'N/A', 'NaN', ''] # Nhận diện mọi biến thể của rỗng
            )
            
            for chunk in chunks:
                # Chuẩn hóa tên cột
                chunk.columns = [c.lower().replace(' ', '_').replace('-', '_') for c in chunk.columns]
                
                # Để đảm bảo các cột chứa '\N' trước đó được hiểu đúng định dạng (Ví dụ: số thay vì chữ)
                # Pandas khi thấy NaN sẽ tự động tối ưu hóa kiểu dữ liệu
                
                if first_chunk:
                    # Lô đầu tiên: Xóa bảng cũ (nếu có) và tạo bảng mới
                    chunk.to_sql(table_name, self.engine, if_exists='replace', index=False)
                    first_chunk = False
                else:
                    # Các lô tiếp theo: Ghi nối tiếp (append) vào bảng đã tạo
                    chunk.to_sql(table_name, self.engine, if_exists='append', index=False)
                
                total_rows += len(chunk)
                
            end_time = time.time()
            logging.info(f"✅ Thành công! Đã nạp {total_rows} dòng vào bảng '{table_name}' (Thời gian: {end_time - start_time:.2f} giây).")
            
        except Exception as e:
            logging.error(f"❌ Lỗi nghiêm trọng khi xử lý {table_name}: {e}")

    def on_created(self, event):
        if not event.is_directory:
            self.process_file(event.src_path)

    def on_modified(self, event):
        if not event.is_directory:
            # Tránh xử lý trùng lặp khi file vừa được tạo và sửa đổi cùng lúc
            pass

class F1Pipeline:
    def __init__(self):
        self.db_url = "postgresql://f1_admin:f1_password@localhost:5432/f1_db"
        self.engine = create_engine(self.db_url)
        self.raw_data_dir = 'data/raw'
        # Thiết lập chunk_size = 10000 dòng cho mỗi lần đẩy vào database
        self.chunk_size = 10000 

    def run_initial_load(self):
        logging.info("🚀 Khởi động pipeline nạp dữ liệu tối ưu RAM...")
        handler = F1DataHandler(self.engine, self.chunk_size)
        for filename in os.listdir(self.raw_data_dir):
            if filename.endswith('.csv'):
                handler.process_file(os.path.join(self.raw_data_dir, filename))
        logging.info("🎉 Hoàn thành nạp dữ liệu ban đầu.")

    def start_watching(self):
        event_handler = F1DataHandler(self.engine, self.chunk_size)
        observer = Observer()
        observer.schedule(event_handler, self.raw_data_dir, recursive=False)
        
        logging.info(f"🕵️ Hệ thống đang giám sát thư mục: {self.raw_data_dir}")
        observer.start()
        try:
            while True:
                time.sleep(5)
        except KeyboardInterrupt:
            observer.stop()
            logging.info("🛑 Đã dừng hệ thống giám sát.")
        observer.join()

if __name__ == "__main__":
    pipeline = F1Pipeline()
    pipeline.run_initial_load()
    pipeline.start_watching()