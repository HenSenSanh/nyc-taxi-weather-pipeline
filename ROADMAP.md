# 2-MONTH DE + AI ENGINEERING ROADMAP (56 DAILY MICRO-TICKETS)

- **Mô hình:** Project-Driven Just-in-Time Learning — **30–45 phút/ngày × 7 ngày/tuần** (không tách bài tập lý thuyết rời và mini-project cuối tuần).
- **Quy tắc chung:** Mỗi ngày đẩy 1 bước/tính năng chạy được vào đúng repo dự án, kèm kiểm chứng thực tế và Feynman Check.
- **Lưu ý tinh chỉnh:** Các ticket Tuần 1 có thể được điều chỉnh độ mịn sau bài kiểm tra đầu vào 3 câu (Day 0 Kick-off).

---

## THÁNG 1 (NGÀY 1–28): PROJECT 1 — END-TO-END BATCH DATA PIPELINE

- **Thư mục:** `project-1-batch-pipeline/`
- **Bài toán:** Kết hợp dữ liệu thực **NYC Yellow Taxi Trip Records (Parquet)** và **Open-Meteo Historical Weather REST API** để phân tích tác động thời tiết lên nhu cầu di chuyển, thời gian chuyến đi và doanh thu theo khung giờ.
- **Tech Stack:** `uv`, Python (`polars`, `pydantic`, `httpx`, `psycopg`, `pytest`, `ruff`), PostgreSQL (Docker Compose), `dbt-postgres`, Parquet.

### Tuần 1 (Ngày 1–7): Môi trường, Docker Postgres & Raw Ingestion (Bronze Landing)
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 1 | Khởi tạo project Python bằng `uv` | `pyproject.toml`, cấu trúc `src/`, `tests/`, cài `ruff` & `pytest`, chạy `uv run` pass | `uv init`, virtual env, `src` layout, `.env.example` |
| Day 2 | Dựng PostgreSQL bằng Docker Compose | `docker-compose.yml` có Postgres 16 + volume + healthcheck, kết nối được bằng `psql` | Docker image, volume persistence, env vars, healthcheck |
| Day 3 | Tải & khám phá NYC Taxi Parquet thật | Script tải 1 tháng NYC Taxi Parquet (lưu vào `data/raw/`), in schema, row count, null stats bằng Polars | Parquet vs CSV, `polars.scan_parquet` (lazy) vs `read_parquet` |
| Day 4 | Viết Weather API Extractor (Open-Meteo) | Client dùng `httpx` kéo dữ liệu thời tiết theo giờ của NYC, hỗ trợ tham số ngày & timeout | REST API, query params, HTTP status codes, timeout |
| Day 5 | Retry, Rate-limit & Structured Logging | Bọc API client bằng retry/backoff, chuẩn hóa `logging` (không dùng `print`), lưu raw JSON theo partition ngày | Idempotent raw landing, exponential backoff, structured logs |
| Day 6 | Schema Validation bằng Pydantic | Định nghĩa Pydantic models kiểm tra record thời tiết & cấu hình pipeline (`pydantic-settings`), reject/log record bẩn | Data contracts, fail-fast vs dead-letter, type coercion |
| Day 7 | Kiểm thử & Audit tuần 1 (End-to-End Raw) | Viết 3–5 `pytest` test (mock API response + validation edge cases), chạy `ruff check` sạch lỗi | Unit test với `pytest`, mocking HTTP, clean code |

### Tuần 2 (Ngày 8–14): Postgres Bronze Layer & Idempotent Loading
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 8 | Thiết kế DDL cho Bronze Schema | File `sql/01_init_bronze.sql` tạo schema `bronze`, bảng `raw_taxi_trips` và `raw_weather_hourly` kèm cột audit (`_ingested_at`, `_source_file`) | DDL, data types Postgres (`TIMESTAMPTZ`, `NUMERIC`, `BIGINT`) |
| Day 9 | Loader Weather -> Postgres (Idempotent) | Script nạp weather JSON vào `bronze.raw_weather_hourly` dùng `INSERT ... ON CONFLICT DO UPDATE` | Primary key, upsert, idempotency khi chạy lại batch |
| Day 10 | Batch Loader NYC Taxi -> Postgres (COPY) | Nạp tập con/full tháng Taxi Parquet vào `bronze.raw_taxi_trips` bằng Postgres `COPY` theo chunk/batch | `COPY` vs row-by-row `INSERT`, batching tránh OOM |
| Day 11 | Idempotency & Backfill cho Taxi Loader | Cơ chế tránh duplicate khi re-run cùng 1 tháng (delete-by-partition-month trong transaction hoặc staging swap) | ACID Transaction, delete-insert pattern, backfill an toàn |
| Day 12 | Data Quality Check bằng SQL thuần | Script chạy các SQL assertion trên Bronze (row count > 0, null rate, khoảng thời gian hợp lệ, giá cước âm) | SQL aggregations, `FILTER (WHERE ...)`, anomaly checks |
| Day 13 | CLI Pipeline Runner | Gom toàn bộ bước Bronze thành CLI chạy 1 lệnh (`uv run python -m ... --month 2024-01`) kèm exit code chuẩn | `argparse`/`typer`, exit codes, config-driven pipeline |
| Day 14 | Integration Test & Re-run Proof | Chạy pipeline 2 lần liên tiếp cùng tham số, chứng minh row count không nhân đôi và test pass | Idempotency verification, empirical testing |

### Tuần 3 (Ngày 15–21): `dbt-postgres` — Silver Layer & Testing
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 15 | Khởi tạo dự án `dbt-postgres` | `dbt_project.yml`, `profiles.yml` (dùng env vars, không hardcode password), `dbt debug` pass | dbt project structure, sources vs models, materializations |
| Day 16 | Khai báo dbt Sources & Freshness | `models/staging/_sources.yml` trỏ vào `bronze.*`, kiểm tra `dbt source freshness` | Source contract, data lineage graph |
| Day 17 | Staging Model `stg_weather_hourly` | Chuẩn hóa timezone UTC/NYC, đặt tên cột chuẩn snake_case, phân loại trạng thái mưa/tuyết | dbt `ref()`/`source()`, CTE style, view vs table |
| Day 18 | Staging Model `stg_taxi_trips` | Lọc rác (khoảng cách <= 0, tổng tiền <= 0, pickup > dropoff), tính `trip_duration_minutes`, tạo surrogate key | Data cleaning rules, deterministic surrogate key (`md5`/hash) |
| Day 19 | Intermediate Model `int_trips_with_weather` | Join chuyến taxi với thời tiết theo giờ pickup (`date_trunc('hour', ...)`), xử lý chuyến không khớp giờ thời tiết | Temporal join, `LEFT JOIN` vs `INNER JOIN`, fan-out check |
| Day 20 | Schema Tests & Custom Data Tests | Thêm `not_null`, `unique`, `accepted_values`, `relationships` + 1 singular test kiểm tra logic nghiệp vụ | Automated data quality trong dbt (`dbt test`) |
| Day 21 | Incremental Model & Performance Check | Chuyển 1 model lớn sang `materialized='incremental'`, chạy `EXPLAIN ANALYZE` kiểm tra query plan | Incremental strategy, `is_incremental()`, Postgres indexes |

### Tuần 4 (Ngày 22–28): Gold Star Schema, Advanced SQL, Parquet Export & Defense
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 22 | Dimension Tables (`dim_date_hour`, `dim_zones`) | Xây bảng chiều thời gian và vùng NYC Taxi Zone Lookup (nạp seed CSV bằng `dbt seed`) | Star Schema (Kimball), `dbt seed`, grain của bảng |
| Day 23 | Fact Table (`fct_trips`) | Xây bảng `fct_trips` chuẩn grain (1 dòng = 1 chuyến), nối khóa ngoại tới các bảng dim | Fact vs Dimension, grain integrity, surrogate keys |
| Day 24 | Marts với Advanced SQL (Window Functions) | Xây `mart_hourly_weather_impact`: tính rolling 3-hour avg fare, % thay đổi demand khi trời mưa (`LAG`, `AVG() OVER`, `RANK`) | CTEs, Window Functions (`PARTITION BY`, `ROWS BETWEEN`) |
| Day 25 | Gold Parquet Export bằng Polars | Script xuất bảng Gold Marts ra `data/gold/` dạng Parquet phân vùng theo ngày/tháng + kiểm tra kích thước nén | Partitioned Parquet, Snappy/Zstd compression, columnar storage |
| Day 26 | End-to-End Orchestration Script & Lint | 1 lệnh chạy full pipeline (Extract -> Bronze -> `dbt build` -> Gold Parquet), pass toàn bộ `ruff` + `pytest` + `dbt test` | End-to-end reproducibility, fail-fast pipeline |
| Day 27 | Architecture README & Lineage Docs | Viết `project-1-batch-pipeline/README.md` (kiến trúc, cách chạy 3 bước, trade-offs, kết quả benchmark thật) | Technical documentation chuẩn portfolio CV |
| Day 28 | Project 1 Defense (Mock Interview) | Demo chạy thực tế end-to-end + trả lời 5 câu phỏng vấn sâu về Project 1 (scaling 100x, schema drift, idempotency) | System design defense cho Junior DE |

---

## THÁNG 2 (NGÀY 29–56): PROJECT 2 — PRODUCTION-GRADE RAG DATA PIPELINE

- **Thư mục:** `project-2-rag-pipeline/`
- **Bài toán:** Xây dựng pipeline dữ liệu AI tự động thu thập tài liệu kỹ thuật / bài báo **ArXiv (cs.DB, cs.AI, cs.SE)**, lưu raw Lakehouse trên **MinIO**, phát hiện thay đổi tăng dần bằng **DuckDB**, điều phối bằng **Prefect**, nhúng vector cục bộ (CPU) lên **Qdrant**, và tự động đánh giá chất lượng RAG bằng **Gemini API Free Tier**.
- **Tech Stack:** `uv`, MinIO (Docker S3), DuckDB, Prefect, `fastembed` / `sentence-transformers` (CPU), Qdrant (Docker), Gemini API Free Tier.

### Tuần 5 (Ngày 29–35): Data Lake (MinIO) & Metadata Change Detection (DuckDB)
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 29 | Khởi tạo Project 2 & Docker Compose | `docker-compose.yml` chạy MinIO (S3 API + Console) + Qdrant, tạo project `uv` sạch | Object Storage (S3), Vector DB service healthcheck |
| Day 30 | ArXiv / Tech Docs Raw Extractor | Script gọi ArXiv API (XML/Atom) lấy 50–100 paper thật (id, title, abstract, authors, published, pdf_url), validate bằng Pydantic | API pagination, XML parsing, rate-limit politeness |
| Day 31 | Raw Snapshot Storage lên MinIO (S3) | Đẩy raw document JSON/Parquet lên bucket `raw-docs/` phân vùng theo `source/date/` bằng `boto3` hoặc `s3fs` | S3-compatible API, bucket/prefix partitioning, immutable raw layer |
| Day 32 | DuckDB Metadata Catalog | Tạo bảng `documents_catalog` trong DuckDB lưu `doc_id`, `s3_key`, `content_hash` (SHA-256), `status`, `updated_at` | DuckDB embedded OLAP, metadata catalog, content hashing |
| Day 33 | Incremental Change Detection | Logic so sánh hash mới vs DuckDB catalog: phân loại `NEW`, `UPDATED`, `UNCHANGED` (bỏ qua `UNCHANGED` không re-embed!) | Change Data Capture / Hash-based deduplication trong AI pipeline |
| Day 34 | Đọc trực tiếp Parquet từ MinIO qua DuckDB | Dùng DuckDB `httpfs` query thẳng dữ liệu raw trên MinIO để thống kê phân bố độ dài văn bản & chủ đề | DuckDB `httpfs`, Lakehouse zero-copy querying |
| Day 35 | Unit Tests cho Ingestion & Change Detection | Test chứng minh chạy lần 2 cùng dữ liệu trả về 0 document cần re-embed, sửa 1 ký tự kích hoạt `UPDATED` | Deterministic hashing tests, idempotency |

### Tuần 6 (Ngày 36–42): Cleaning, Chunking & Local CPU Embedding
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 36 | Text Cleaning & Normalization | Làm sạch ký tự LaTeX/whitespace/newlines rác mà không làm hỏng ngữ nghĩa kỹ thuật, kiểm tra thống kê trước/sau | Text preprocessing cho RAG, garbage-in garbage-out |
| Day 37 | Deterministic Chunking Engine | Viết chunker tách tài liệu theo kích thước & overlap cấu hình được, giữ nguyên metadata (`doc_id`, `chunk_idx`, `title`, `published_year`, `category`) | Fixed-size vs recursive/semantic chunking, overlap trade-offs |
| Day 38 | Deterministic Chunk IDs & Lineage | Sinh `chunk_id = uuid5(doc_id + chunk_idx + content_hash)`, ghi bảng `chunks_manifest` vào DuckDB | Idempotent vector IDs, xử lý orphan chunks khi doc cập nhật |
| Day 39 | Local CPU Embedding Pipeline | Tích hợp `fastembed` (hoặc `sentence-transformers` model nhẹ như `BAAI/bge-small-en-v1.5`), batch encode và đo tốc độ chunks/sec | Dense vector embeddings, cosine similarity, batch size vs RAM |
| Day 40 | Embedding Cache & Parquet Persistence | Lưu vector + metadata thành Silver Parquet lên MinIO (`silver-chunks/`) để tách biệt bước Embed và bước Index | Decoupling compute-heavy embedding khỏi Vector DB indexing |
| Day 41 | Kiểm tra chất lượng Chunk & Embedding | Script sanity-check: kiểm tra dimension đồng nhất, không có NaN/zero vector, test độ tương đồng cosine trên cặp câu gần/xa nghĩa | Vector sanity checks, cosine distance verification |
| Day 42 | Test & Refactor Tuần 6 | `pytest` cho chunker (edge cases: text ngắn hơn chunk size, text rỗng, deterministic ID) + `ruff check` | Clean modular pipeline design |

### Tuần 7 (Ngày 43–49): Vector Indexing (Qdrant) & Orchestration (Prefect)
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 43 | Qdrant Collection & Payload Indexes | Tạo collection Qdrant với đúng vector size, Cosine distance, và payload indexes cho `category`, `published_year`, `doc_id` | HNSW index, payload filtering, collection schema |
| Day 44 | Idempotent Upsert & Stale Chunk Deletion | Nạp chunks lên Qdrant theo batch; khi `doc_id` là `UPDATED`, xóa chunk cũ trước khi upsert chunk mới | Vector DB consistency, stale chunk problem |
| Day 45 | Semantic Search + Metadata Filtering CLI | Viết module retriever hỗ trợ top-K search kết hợp filter (ví dụ chỉ tìm paper `cs.DB` sau năm 2023), trả kèm score và metadata | Filtered ANN search, score threshold |
| Day 46 | Đóng gói Prefect Tasks & Flow | Chuyển pipeline (`ingest -> detect_changes -> chunk -> embed -> index`) thành Prefect `@task` và `@flow` có retries & logging | Prefect Flows/Tasks, retries, task state observability |
| Day 47 | Incremental Prefect Run & State Tracking | Cập nhật trạng thái `INDEXED` trong DuckDB sau khi Qdrant upsert thành công; chạy lại flow chứng minh skip toàn bộ doc cũ | Transactional checkpointing, failure recovery |
| Day 48 | Schedule / Deployment cục bộ | Cấu hình lịch chạy tự động định kỳ (Prefect serve/deployment) + chạy thử tham số backfill theo category | Orchestration scheduling, parameterized runs |
| Day 49 | Failure Injection Test | Mô phỏng lỗi mạng/Qdrant tạm dừng giữa chừng, chứng minh Prefect retry và lần chạy tiếp theo không làm duplicate vector | Fault tolerance trong Data-to-AI pipelines |

### Tuần 8 (Ngày 50–56): Grounded RAG, Automated Evaluation & Final Interview Defense
| Ngày | Ticket | Deliverable chính | Kiến thức Just-in-Time |
| :--- | :--- | :--- | :--- |
| Day 50 | Grounded Generation với Gemini API | Kết nối Retriever + Gemini API Free Tier: sinh câu trả lời bắt buộc trích dẫn `[doc_id]`, từ chối bịa khi context không đủ | Grounded prompting, citation enforcement, hallucination control |
| Day 51 | Xây dựng Golden Evaluation Dataset | Tạo bộ 20–25 câu hỏi thật có gắn `expected_doc_ids` và câu trả lời tham chiếu (JSONL) từ chính corpus đã nạp | RAG evaluation design, ground truth curation |
| Day 52 | Retrieval Evaluation Metrics | Viết script tự động đo **Hit Rate@K**, **Recall@K**, **MRR@K** trên Golden Dataset, xuất báo cáo JSON/Markdown | Information Retrieval metrics (Recall@K, MRR) |
| Day 53 | End-to-End Generation Evaluation | Dùng Gemini làm LLM-as-a-Judge chấm **Faithfulness (Groundedness)** và **Answer Relevance** theo thang điểm rõ ràng, lưu kết quả vào DuckDB | LLM-as-a-Judge, eval versioning, prompt/chunk comparison |
| Day 54 | Experiment: So sánh 2 cấu hình Chunking | Chạy thực nghiệm so sánh 2 `chunk_size` (hoặc top-K) bằng bộ Eval vừa xây, ghi bảng số liệu thật sự cải thiện hay giảm | Data-driven AI engineering, ablation testing |
| Day 55 | Portfolio README & Architecture Diagram | Hoàn thiện `project-2-rag-pipeline/README.md` (sơ đồ luồng MinIO -> DuckDB -> Prefect -> Qdrant -> Eval, số liệu eval thật, hướng dẫn chạy) | Production AI portfolio presentation |
| Day 56 | Final Graduation Mock Interview | Bảo vệ tổng hợp cả 2 dự án (DE Batch + DE-to-AI RAG) theo chuẩn phỏng vấn Junior Data & AI Engineer thực tế | End-to-end interview readiness |
