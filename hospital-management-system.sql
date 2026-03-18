USE master
GO
-- 1. THIẾT LẬP CƠ SỞ DỮ LIỆU
-- 1. Đặt database vào chế độ Single User (Ngắt kết nối)
IF DB_ID('Group_1') IS NOT NULL
BEGIN
    ALTER DATABASE Group_1 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
END
GO

-- 2. Xóa database (nếu đã bị ngắt kết nối sẽ thành công)
DROP DATABASE IF EXISTS Group_1;
GO

-- 3. Tạo lại database và chuyển sang sử dụng
CREATE DATABASE Group_1;
GO
USE Group_1;
GO

---------------------------------------------------------------------
-- 2. ĐỊNH NGHĨA CÁC BẢNG CHÍNH VÀ QUAN HỆ (CORE TABLES & RELATIONSHIPS)
---------------------------------------------------------------------

--- TABLE 1: user_account (Thông tin tất cả người dùng: BS, BN, NV)
CREATE TABLE user_account (
    user_id INT IDENTITY(1,1) PRIMARY KEY,
    password VARCHAR(255) NOT NULL,
    full_name NVARCHAR(100) NOT NULL,
    dob DATE, 
    sex NVARCHAR(10),
    phone VARCHAR(15) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    address NVARCHAR(255),
    status NVARCHAR(20) NOT NULL DEFAULT N'Active',
    create_at DATETIME DEFAULT GETDATE(),
    role NVARCHAR(20) NOT NULL,

    -- identity_document
    id_type NVARCHAR(20),
    id_number VARCHAR(50),
    id_expiration_date DATE
);
GO

--- TABLE 2-4: department, specialty, facility (Danh mục tổ chức)

--- TABLE 2: department
CREATE TABLE department (
    department_id INT IDENTITY(1,1) PRIMARY KEY,
    department_code VARCHAR(20) UNIQUE,
    department_name NVARCHAR(100) NOT NULL,
    description NVARCHAR(MAX),
    status NVARCHAR(20),
    phone VARCHAR(15) NOT NULL,
    email VARCHAR(255) NOT NULL
);
GO

--- TABLE 3: specialty
CREATE TABLE specialty (
    specialty_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    description NVARCHAR(MAX)
);
GO

--- TABLE 4: facility
CREATE TABLE facility (
    facility_id INT IDENTITY(1,1) PRIMARY KEY,
    facility_name NVARCHAR(100) NOT NULL,
    hotline VARCHAR(15) NOT NULL,
    email VARCHAR(255),
    address NVARCHAR(255) NOT NULL
);
GO

--- TABLE 5-6: service_catalog, medication (Danh mục y tế)

--- TABLE 5: service_catalog
CREATE TABLE service_catalog (
    service_id INT IDENTITY(1,1) PRIMARY KEY,
    service_name NVARCHAR(255) NOT NULL,
    service_type NVARCHAR(50) NOT NULL, --- (Tests, Procedures, Examinations) (Xét nghiệm, Thủ thuật, Khám)
    cost DECIMAL(10, 2) NOT NULL DEFAULT 0,
    description NVARCHAR(MAX),
    default_unit NVARCHAR(20),
    def_ref_low DECIMAL(10, 2),
    def_ref_high DECIMAL(10, 2)
);
GO

--- TABLE 6: medication
CREATE TABLE medication (
    medication_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    description NVARCHAR(MAX),
    manufacturer_name NVARCHAR(100),
    unit NVARCHAR(20),
    initial_quantity INT DEFAULT 0,
    expire_date DATE
);
GO

--- TABLE 7-8: doctor, patient (Phân loại vai trò chi tiết)

--- TABLE 7: doctor
CREATE TABLE doctor (
    user_id INT PRIMARY KEY,
    hire_date DATE,
    department_id INT,
    specialty_id INT,
    CONSTRAINT fk_doctor_user
        FOREIGN KEY (user_id)
        REFERENCES user_account(user_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_doctor_department
        FOREIGN KEY (department_id)
        REFERENCES department(department_id)
        ON DELETE SET NULL,
    CONSTRAINT fk_doctor_specialty
        FOREIGN KEY (specialty_id)
        REFERENCES specialty(specialty_id)
        ON DELETE SET NULL
);
GO

--- TABLE 8: patient
CREATE TABLE patient (
    user_id INT PRIMARY KEY,
    bhyt_no VARCHAR(50) UNIQUE,
    CONSTRAINT fk_patient_user
        FOREIGN KEY (user_id)
        REFERENCES user_account(user_id)
        ON DELETE CASCADE
);
GO

--- TABLE 9: appointment (Quản lý lịch hẹn khám)
CREATE TABLE appointment (
    appointment_id INT IDENTITY(1,1) PRIMARY KEY,
    appointment_date DATETIME NOT NULL,
    status NVARCHAR(20) NOT NULL DEFAULT 'Pending confirmation', --- (Chờ, Xác nhận, Hủy, Hoàn thành)
    note NTEXT,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    facility_id INT NOT NULL,
    CONSTRAINT fk_appt_patient
        FOREIGN KEY (patient_id)
        REFERENCES patient(user_id),
        -- Không CASCADE, vì xóa bệnh nhân không nên xóa lịch hẹn cũ
    CONSTRAINT fk_appt_doctor
        FOREIGN KEY (doctor_id)
        REFERENCES doctor(user_id),
    CONSTRAINT fk_appt_facility
        FOREIGN KEY (facility_id)
        REFERENCES facility(facility_id)
);
GO

--- TABLE 10: medical_record (Hồ sơ/Bệnh án)
CREATE TABLE medical_record (
    record_id INT IDENTITY(1,1) PRIMARY KEY,
    start_date DATETIME DEFAULT GETDATE(),
    end_date DATETIME,
    status NVARCHAR(20) NOT NULL DEFAULT 'Under treatment', --- Đang điều trị, Hoàn thành
    diagnosis NVARCHAR(MAX),
    note NVARCHAR(MAX),
    create_at DATETIME DEFAULT GETDATE(),
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    CONSTRAINT fk_record_patient
        FOREIGN KEY (patient_id)
        REFERENCES patient(user_id),
    CONSTRAINT fk_record_doctor
        FOREIGN KEY (doctor_id)
        REFERENCES doctor(user_id)
);
GO

--- TABLE 11 & 12: prescription & prescription_detail (Đơn thuốc và chi tiết thuốc)

--- TABLE 11: prescription
CREATE TABLE prescription (
    prescription_id INT IDENTITY(1,1) PRIMARY KEY,
    note NVARCHAR(MAX),
    doctor_id INT NOT NULL,
    patient_id INT NOT NULL,
    record_id INT NOT NULL,
    CONSTRAINT fk_presc_doctor
        FOREIGN KEY (doctor_id)
        REFERENCES doctor(user_id),
    CONSTRAINT fk_presc_patient
        FOREIGN KEY (patient_id)
        REFERENCES patient(user_id),
    CONSTRAINT fk_presc_record
        FOREIGN KEY (record_id)
        REFERENCES medical_record(record_id)
        ON DELETE CASCADE -- Nếu xóa bệnh án thì xóa luôn Đơn thuốc
);
GO

--- TABLE 12: prescription_detail
CREATE TABLE prescription_detail (
    prescription_id INT NOT NULL,
    medication_id INT NOT NULL,
    dosage NVARCHAR(50),   --- (500mg)
    frequency NVARCHAR(50),--- (2 lần/ngày)
    duration NVARCHAR(50), --- (5 ngày)
    instructions NVARCHAR(255), --- (Uống sau khi ăn)
    restrictions NVARCHAR(MAX),
    PRIMARY KEY (prescription_id, medication_id),
    CONSTRAINT fk_detail_prescription
        FOREIGN KEY (prescription_id)
        REFERENCES prescription(prescription_id)
        ON DELETE CASCADE, -- Phụ thuộc hoàn toàn vào đơn thuốc
    CONSTRAINT fk_detail_medication
        FOREIGN KEY (medication_id)
        REFERENCES medication(medication_id)
        ON DELETE NO ACTION -- Không cho xóa thuốc nếu đã được kê
);
GO

--- TABLE 13 & 14: invoice & transactions (Quản lý thanh toán)

--- TABLE 13:invoice
CREATE TABLE invoice (
    invoice_id INT IDENTITY(1,1) PRIMARY KEY,
    total_amount DECIMAL(12, 2) NOT NULL DEFAULT 0,
    issued_at DATETIME DEFAULT GETDATE(),
    paid_at DATETIME,
    status NVARCHAR(20) NOT NULL DEFAULT 'Unpaid', --- (Chưa thanh toán, Đã thanh toán)
    tax_status NVARCHAR(20),
    record_id INT NOT NULL,
    CONSTRAINT fk_invoice_record
        FOREIGN KEY (record_id)
        REFERENCES medical_record(record_id)
        ON DELETE NO ACTION -- Không cho xóa bệnh án nếu đã có hóa đơn
);
GO

-- Bảng này lưu trữ chi tiết từng mục chi phí (dịch vụ, thuốc) của một hóa đơn
CREATE TABLE invoice_detail (
    invoice_detail_id INT IDENTITY(1,1) PRIMARY KEY,
    invoice_id INT NOT NULL,
    item_type NVARCHAR(50) NOT NULL,    -- 'Service' (Dịch vụ) hoặc 'Medication' (Thuốc)
    item_id INT NOT NULL,               -- ID của Dịch vụ (service_catalog.service_id) hoặc Thuốc (medication.medication_id)
    quantity INT NOT NULL DEFAULT 1,
    unit_price DECIMAL(10, 2) NOT NULL, -- Đơn giá tại thời điểm xuất hóa đơn
    
    CONSTRAINT fk_invdetail_invoice
        FOREIGN KEY (invoice_id)
        REFERENCES invoice(invoice_id)
        ON DELETE CASCADE, -- Xóa Hóa đơn thì xóa Chi tiết
);
GO

--- TABLE 14: transactions
CREATE TABLE transactions (
    transactions_id INT IDENTITY(1,1) PRIMARY KEY,
    amount DECIMAL(12, 2) NOT NULL,
    transactions_date DATETIME DEFAULT GETDATE(),
    payment_method NVARCHAR(20) NOT NULL, --- (Tiền mặt, Thẻ...)
    status NVARCHAR(20) NOT NULL DEFAULT 'Complete', --- (Thành công, Thất bại)
    note NTEXT,
    invoice_id INT NOT NULL,
    CONSTRAINT fk_trans_invoice
        FOREIGN KEY (invoice_id)
        REFERENCES invoice(invoice_id)
        ON DELETE NO ACTION -- Không cho xóa hóa đơn nếu đã có giao dịch
);
GO
GO

--- TABLE 15: lab (Yêu cầu Xét nghiệm/Chẩn đoán hình ảnh)

--- TABLE 15: lab
CREATE TABLE lab (
    lab_id INT IDENTITY(1,1) PRIMARY KEY,
    ordered_at DATETIME NOT NULL DEFAULT GETDATE(),
    status NVARCHAR(30) NOT NULL DEFAULT N'Chờ lấy mẫu',
    priority NVARCHAR(10) NOT NULL DEFAULT N'Normal',
    doctor_id INT NOT NULL,
    record_id INT NOT NULL,
    service_id INT NOT NULL,
    result_text NVARCHAR(MAX), 
    reported_at DATETIME,

    CONSTRAINT fk_lab_doctor
        FOREIGN KEY (doctor_id)
        REFERENCES doctor(user_id),
    CONSTRAINT fk_lab_record
        FOREIGN KEY (record_id)
        REFERENCES medical_record(record_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_lab_service
        FOREIGN KEY (service_id)
        REFERENCES service_catalog(service_id)
);
GO

---------------------------------------------------------------------
-- 3. STORED PROCEDURES (QUẢN LÝ THÊM DỮ LIỆU CƠ BẢN)
---------------------------------------------------------------------

--- Procedure Thêm khoa ---
CREATE PROCEDURE InsertDepartment
    @Code VARCHAR(20),
    @Name NVARCHAR(100),
    @Description NVARCHAR(MAX),
    @Status NVARCHAR(20),
    @Phone VARCHAR(15),
    @Email VARCHAR(255)
AS
BEGIN
    --- Kiểm tra ràng buộc NOT NULL
    IF @Name IS NULL OR @Name = ''
    BEGIN
        RAISERROR(N'Tên khoa (department_name) không được để trống.', 16, 1);
        RETURN;
    END
    IF @Phone IS NULL OR @Phone = ''
    BEGIN
        RAISERROR(N'Số điện thoại (phone) không được để trống.', 16, 1);
        RETURN;
    END
    IF @Email IS NULL OR @Email = ''
    BEGIN
        RAISERROR(N'Email không được để trống.', 16, 1);
        RETURN;
    END
    --- kiểm tra ràng buộc UNIQUE tránh trùng
    IF EXISTS (SELECT 1 FROM department WHERE department_code = @Code)
    BEGIN
        RAISERROR(N'Mã code của khoa (department_code) đã tồn tại. Vui lòng chọn mã khác.', 16, 1);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM department WHERE email = @Email)
    BEGIN
        RAISERROR(N'Email này đã được sử dụng cho một khoa khác.', 16, 1);
        RETURN;
    END
    --- INSERT
    INSERT INTO department (department_code, department_name, description, status, phone, email)
    VALUES (@Code, @Name, @Description, @Status, @Phone, @Email);
END
GO

--- Insert
EXEC InsertDepartment 'NOITQ', N'Khoa Nội tổng quát (General Medicine)', N'Khám, chẩn đoán, điều trị các bệnh nội khoa thông thường.', N'Hoạt động', '02431000001', 'noitq@SmHospital.vn';
GO 
EXEC InsertDepartment 'NGOITH', N'Khoa Ngoại tổng hợp (General Surgery)', N'Phẫu thuật, tiểu phẫu, xử lý các ca ngoại khoa.', N'Hoạt động', '02431000002', 'ngoith@SmHospital.vn';
GO 
EXEC InsertDepartment 'NHI', N'Khoa Nhi (Pediatrics)', N'Khám và điều trị cho trẻ em.', N'Hoạt động', '02431000003', 'nhi@SmHospital.vn';
GO 
EXEC InsertDepartment 'SANPK', N'Khoa Sản - Phụ khoa (Obstetrics & Gynecology)', N'Chăm sóc sức khỏe phụ nữ, sinh sản, thai sản.', N'Hoạt động', '02431000004', 'sanphukhoa@SmHospital.vn';
GO 
EXEC InsertDepartment 'TMH', N'Khoa Tai - Mũi - Họng (Otolaryngology / ENT)', N'Chẩn đoán và điều trị các bệnh về tai, mũi, họng.', N'Hoạt động', '02431000005', 'tmh@SmHospital.vn';
GO 
EXEC InsertDepartment 'MAT', N'Khoa Mắt (Ophthalmology)', N'Khám và điều trị các bệnh lý về mắt.', N'Hoạt động', '02431000006', 'mat@SmHospital.vn';
GO 
EXEC InsertDepartment 'RHM', N'Khoa Răng - Hàm - Mặt (Dentistry)', N'Điều trị các bệnh lý răng miệng, thẩm mỹ nha khoa.', N'Hoạt động', '02431000007', 'rhm@SmHospital.vn';
GO 
EXEC InsertDepartment 'DL', N'Khoa Da liễu (Dermatology)', N'Chẩn đoán và điều trị các bệnh về da, tóc, móng.', N'Hoạt động', '02431000008', 'dalieu@SmHospital.vn';
GO 
EXEC InsertDepartment 'TM', N'Khoa Tim mạch (Cardiology)', N'Khám và điều trị các bệnh liên quan đến tim và hệ tuần hoàn.', N'Hoạt động', '02431000009', 'tim_mach@SmHospital.vn';
GO 
EXEC InsertDepartment 'HH', N'Khoa Hô hấp (Pulmonology)', N'Chuyên về các bệnh phổi và đường hô hấp.', N'Hoạt động', '02431000010', 'hohap@SmHospital.vn';
GO 
EXEC InsertDepartment 'CC', N'Khoa Cấp cứu (Emergency Department)', N'Tiếp nhận, cấp cứu các ca bệnh khẩn cấp.', N'Hoạt động', '02431000011', 'capcuu@SmHospital.vn';
GO 
EXEC InsertDepartment 'XN', N'Khoa Xét nghiệm (Laboratory)', N'Thực hiện các xét nghiệm máu, nước tiểu, sinh hóa.', N'Hoạt động', '02431000012', 'xetnghiem@SmHospital.vn';
GO 
EXEC InsertDepartment 'CDHA', N'Khoa Chẩn đoán hình ảnh (Radiology)', N'Thực hiện siêu âm, X-quang, MRI, CT.', N'Hoạt động', '02431000013', 'cdha@SmHospital.vn';
GO 
EXEC InsertDepartment 'DUOC', N'Khoa Dược (Pharmacy)', N'Cung cấp thuốc và tư vấn sử dụng thuốc cho bệnh nhân.', N'Hoạt động', '02431000014', 'duoc@SmHospital.vn';
GO 
EXEC InsertDepartment 'DD', N'Khoa Dinh dưỡng (Nutrition)', N'Tư vấn chế độ ăn uống cho bệnh nhân.', N'Ngừng hoạt động', '02431000015', 'dinhduong@SmHospital.vn';
GO

--- Procedure Thêm Chuyên khoa (specialty)
CREATE PROCEDURE InsertSpecialty
    @Name NVARCHAR(100),
    @Description NVARCHAR(MAX)
AS
BEGIN
    --- Kiểm tra ràng buộc NOT NULL cho tên chuyên khoa
    IF @Name IS NULL OR @Name = ''
    BEGIN
        RAISERROR(N'Tên chuyên khoa không được để trống.', 16, 1);
        RETURN;
    END
    --- Kiểm tra ràng buộc UNIQUE
    IF EXISTS (SELECT 1 FROM specialty WHERE name = @Name)
    BEGIN
        RAISERROR(N'Chuyên khoa này đã tồn tại trong danh mục.', 16, 1);
        RETURN;
    END
    --- INSERT
    INSERT INTO specialty (name, description)
    VALUES (@Name, @Description);
END
GO

--- Insert
EXEC InsertSpecialty N'Nội khoa Tổng quát (Internal Medicine)', N'Chuyên khám, chẩn đoán và điều trị các bệnh lý nội khoa phức tạp.'; 
GO
EXEC InsertSpecialty N'Ngoại khoa Tổng quát (General Surgery)', N'Thực hiện các ca phẫu thuật, can thiệp ngoại khoa cơ bản.';
GO
EXEC InsertSpecialty N'Nhi khoa (Pediatrics)', N'Chuyên khám và điều trị các bệnh lý ở trẻ sơ sinh, trẻ nhỏ và trẻ vị thành niên.';
GO
EXEC InsertSpecialty N'Sản Phụ khoa (Obstetrics & Gynecology)', N'Chuyên chăm sóc sức khỏe sinh sản, thai kỳ và bệnh lý phụ khoa.'; 
GO
EXEC InsertSpecialty N'Tai Mũi Họng (Otolaryngology)', N'Chuyên chẩn đoán và điều trị các bệnh lý của tai, mũi, họng và vùng đầu cổ.';
GO
EXEC InsertSpecialty N'Nhãn khoa (Ophthalmology)', N'Chuyên khám, điều trị nội khoa và phẫu thuật các bệnh lý về mắt.'; 
GO
EXEC InsertSpecialty N'Răng Hàm Mặt (Dentistry)', N'Chẩn đoán, điều trị các bệnh lý răng miệng, nha chu và thẩm mỹ nha khoa.';
GO
EXEC InsertSpecialty N'Da Liễu (Dermatology)', N'Chuyên khám và điều trị các bệnh lý về da, tóc, móng và các bệnh lây truyền qua đường tình dục.'; 
GO
EXEC InsertSpecialty N'Tim Mạch (Cardiology)', N'Chuyên chẩn đoán và điều trị các bệnh lý của tim và hệ thống mạch máu.';
GO
EXEC InsertSpecialty N'Hô Hấp (Pulmonology)', N'Chuyên sâu về các bệnh lý phổi và đường hô hấp.'; 
GO
EXEC InsertSpecialty N'Cấp Cứu (Emergency Medicine)', N'Quản lý và cấp cứu các tình trạng bệnh lý, chấn thương nguy hiểm đến tính mạng.'; 
GO
EXEC InsertSpecialty N'Chẩn đoán Hình ảnh (Radiology)', N'Sử dụng các phương tiện kỹ thuật (X-quang, CT, MRI, siêu âm) để chẩn đoán bệnh.'; 
GO
EXEC InsertSpecialty N'Gây Mê Hồi Sức (Anesthesiology)', N'Thực hiện gây mê, kiểm soát đau và hồi sức bệnh nhân trước, trong, và sau phẫu thuật.'; 
GO
EXEC InsertSpecialty N'Ung Bướu (Oncology)', N'Chuyên chẩn đoán và điều trị các bệnh lý ung thư.';
GO
EXEC InsertSpecialty N'Nội Tiết (Endocrinology)', N'Chuyên khám và điều trị các rối loạn nội tiết và chuyển hóa (như tiểu đường, tuyến giáp).'; 
GO

--- Procedure Thêm Cơ sở Y tế (facility)
CREATE PROCEDURE InsertFacility
    @Name NVARCHAR(100),
    @Hotline VARCHAR(15),
    @Email VARCHAR(255),
    @Address NVARCHAR(255)
AS
BEGIN
    --- Kiểm tra ràng buộc NOT NULL
    IF @Name IS NULL OR @Name = ''
    BEGIN
        RAISERROR(N'Tên cơ sở y tế (Name) không được để trống.', 16, 1);
        RETURN;
    END
    --- Kiểm tra ràng buộc UNIQUE
    IF EXISTS (SELECT 1 FROM facility WHERE facility_name = @Name)
    BEGIN
        RAISERROR(N'Cơ sở y tế này đã tồn tại trong danh mục.', 16, 1);
        RETURN;
    END
    --- INSERT
    INSERT INTO facility (facility_name, hotline, email, address)
    VALUES (@Name, @Hotline, @Email, @Address);
END
GO

EXEC InsertFacility N'SMHP Hà Nội', '0243100999', 'HCMSMHP@SmHospital.vn', N'Đống Đa, Hà Nội';
GO
EXEC InsertFacility N'SMHP Hồ Chí Minh', '0283900888', 'HCMSMHP@SmHospital.vn', N'Đường CMT8, Quận 3, TP. Hồ Chí Minh';
GO

--- Procedure thêm Danh mục Dịch vụ (service_catalog)

CREATE PROCEDURE InsertService
    @Name NVARCHAR(255),
    @Type NVARCHAR(50),
    @Cost DECIMAL(10, 2),
    @Description NVARCHAR(MAX),
    @DefaultUnit NVARCHAR(20),
    @RefLow DECIMAL(10, 2) = NULL, -- Giá trị mặc định là NULL nếu không cung cấp
    @RefHigh DECIMAL(10, 2) = NULL
AS
BEGIN
    --- Kiểm tra ràng buộc NOT NULL
    IF @Name IS NULL OR @Name = ''
    BEGIN
        RAISERROR(N'Tên dịch vụ không được để trống.', 16, 1);
        RETURN;
    END

    --- Kiểm tra ràng buộc UNIQUE
    IF EXISTS (SELECT 1 FROM service_catalog WHERE service_name = @Name)
    BEGIN
        RAISERROR(N'Dịch vụ này đã tồn tại trong danh mục.', 16, 1);
        RETURN;
    END
    
    --- INSERT
    INSERT INTO service_catalog (service_name, service_type, cost, description, default_unit, def_ref_low, def_ref_high)
    VALUES (@Name, @Type, @Cost, @Description, @DefaultUnit, @RefLow, @RefHigh);
END
GO

--- INSERT
INSERT INTO service_catalog (service_name, service_type, cost, default_unit)
VALUES
-- Dịch vụ khám và chẩn đoán
(N'Khám sức khỏe tổng quát (General health check-up)', N'Khám/Chẩn đoán', 500000.00, N'Lần'),
(N'Khám chuyên khoa', N'Khám/Chẩn đoán', 350000.00, N'Lần'),
(N'Xét nghiệm Sinh hóa/Huyết học/Vi sinh', N'Khám/Chẩn đoán', 250000.00, N'Lần'),
(N'Chẩn đoán hình ảnh: Siêu âm', N'Khám/Chẩn đoán', 200000.00, N'Lần'),
(N'Chẩn đoán hình ảnh: X-quang', N'Khám/Chẩn đoán', 250000.00, N'Lần'),
(N'Chẩn đoán hình ảnh: CT-Scan', N'Khám/Chẩn đoán', 1800000.00, N'Lần'),
(N'Chẩn đoán hình ảnh: MRI', N'Khám/Chẩn đoán', 3500000.00, N'Lần'),
(N'Nội soi tiêu hóa', N'Khám/Chẩn đoán', 800000.00, N'Lần'),
(N'Nội soi tai mũi họng', N'Khám/Chẩn đoán', 300000.00, N'Lần'),
(N'Điện tim', N'Khám/Chẩn đoán', 120000.00, N'Lần'),
(N'Điện não', N'Khám/Chẩn đoán', 180000.00, N'Lần'),
(N'Đo chức năng hô hấp', N'Khám/Chẩn đoán', 220000.00, N'Lần'),

-- Dịch vụ điều trị nội trú và ngoại trú
(N'Điều trị nội khoa (Tim mạch, Hô hấp...)', N'Điều trị', 150000.00, N'Ngày'),
(N'Phẫu thuật/Tiểu phẫu', N'Điều trị', 5000000.00, N'Ca'),
(N'Sản – Sinh thường', N'Điều trị', 8000000.00, N'Ca'),
(N'Sản – Sinh mổ', N'Điều trị', 15000000.00, N'Ca'),
(N'Kế hoạch hóa gia đình (đặt vòng)', N'Điều trị', 500000.00, N'Lần'),
(N'Phục hồi chức năng/Vật lý trị liệu', N'Điều trị', 100000.00, N'Buổi'),
(N'Điều trị ngoại trú bệnh mạn tính', N'Điều trị', 100000.00, N'Lần'),

-- Dịch vụ cấp cứu và hỗ trợ y tế khẩn cấp
(N'Cấp cứu 24/7 (Phí ban đầu)', N'Cấp cứu', 250000.00, N'Lần'),
(N'Vận chuyển cấp cứu bằng xe cứu thương', N'Cấp cứu', 1000000.00, N'Lần'),
(N'Hồi sức tích cực – ICU (Phí dịch vụ)', N'Cấp cứu', 800000.00, N'Ngày'),
(N'Phòng chăm sóc đặc biệt – CCU (Phí dịch vụ)', N'Cấp cứu', 600000.00, N'Ngày'),

-- Dịch vụ hỗ trợ điều trị
(N'Nhà thuốc bệnh viện (Phí phục vụ)', N'Hỗ trợ', 50000.00, N'Lần'),
(N'Dịch vụ tiêm ngừa, chích thuốc', N'Hỗ trợ', 70000.00, N'Lần'),
(N'Xét nghiệm nhanh tại chỗ (POCT)', N'Hỗ trợ', 150000.00, N'Lần'),
(N'Tư vấn Dinh dưỡng – chế độ ăn', N'Hỗ trợ', 120000.00, N'Buổi'),
(N'Tâm lý – trị liệu tinh thần', N'Hỗ trợ', 400000.00, N'Buổi'),
(N'Trị liệu ngôn ngữ', N'Hỗ trợ', 150000.00, N'Buổi'),

-- Dịch vụ đặc biệt và chuyên sâu
(N'Khám và điều trị ung thư (Oncology)', N'Chuyên sâu', 500000.00, N'Lần'),
(N'Thẩm mỹ – tạo hình', N'Chuyên sâu', 8000000.00, N'Ca');
GO

--- Procedure Thêm Danh mục Thuốc (medication)
CREATE PROCEDURE InsertMedication
    @Name NVARCHAR(100),
    @Description NVARCHAR(MAX),
    @Manufacturer NVARCHAR(100),
    @Unit NVARCHAR(20),
    @InitialQuantity INT,
    @ExpireDate DATE
AS
BEGIN
    IF @Name IS NULL OR @Name = ''
    BEGIN
        RAISERROR(N'Tên thuốc (Name) không được để trống.', 16, 1);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM medication WHERE name = @Name)
    BEGIN
        RAISERROR(N'Thuốc này đã tồn tại trong danh mục.', 16, 1);
        RETURN;
    END
    IF @InitialQuantity <= 50 OR @InitialQuantity >= 10000
    BEGIN
        RAISERROR(N'Số lượng phải lớn hơn 50 và nhỏ hơn 10000.', 16, 1);
        RETURN;
    END
    IF @ExpireDate <= DATEADD(year, 1, GETDATE())
    BEGIN
        RAISERROR(N'Hạn sử dụng phải lớn hơn ít nhất 1 năm kể từ ngày nhập.', 16, 1);
        RETURN;
    END
    INSERT INTO medication (name, description, manufacturer_name, unit, initial_quantity, expire_date)
    VALUES (@Name, @Description, @Manufacturer, @Unit, @InitialQuantity, @ExpireDate);
END
GO

--- 3. 113 loại thuốc mẫu 
INSERT INTO medication (name, description, manufacturer_name, unit, initial_quantity, expire_date)
VALUES
-- Khoa Nội (Tổng quát, Tim mạch, Hô hấp, Nội tiết, Tiêu hóa)
(N'Paracetamol 500mg', N'Giảm đau, hạ sốt', N'Traphaco', N'Viên nén', 5000, '2030-05-15'),
(N'Ibuprofen 400mg', N'Kháng viêm không steroid (Giảm đau)', N'Pfizer', N'Viên bọc film', 3000, '2031-11-20'),
(N'Aspirin 81mg', N'Chống kết tập tiểu cầu (Ngừa đột quỵ)', N'Bayer', N'Viên bao tan', 8000, '2032-10-01'),
(N'Metformin 850mg', N'Điều trị tiểu đường Type 2', N'Merck', N'Viên nén', 4500, '2033-08-12'),
(N'Gliclazide 30mg MR', N'Điều trị tiểu đường Type 2 (Kích thích tiết Insulin)', N'Servier', N'Viên nén', 1500, '2029-12-25'),
(N'Sitagliptin 100mg', N'Điều trị tiểu đường Type 2 (DPP-4)', N'MSD', N'Viên nén', 800, '2030-11-10'),
(N'Insulin Aspart (NovoRapid)', N'Insulin tác dụng nhanh (Điều trị tiểu đường)', N'Novo Nordisk', N'Bút tiêm', 500, '2029-06-30'),
(N'Insulin Glargine (Lantus)', N'Insulin nền (Điều trị tiểu đường)', N'Sanofi', N'Bút tiêm', 600, '2030-07-22'),
(N'Atorvastatin 20mg', N'Giảm mỡ máu (Cholesterol)', N'Pfizer', N'Viên bọc film', 7000, '2034-01-15'),
(N'Fenofibrate 160mg', N'Giảm mỡ máu (Triglyceride)', N'Abbott', N'Viên bọc film', 2500, '2031-09-05'),
(N'Amlodipine 5mg', N'Điều trị cao huyết áp', N'Stellapharm', N'Viên nén', 9000, '2033-03-10'),
(N'Clopidogrel 75mg', N'Chống đông máu, ngừa huyết khối', N'Sanofi', N'Viên bọc film', 3500, '2032-05-18'),
(N'Losartan 50mg', N'Điều trị cao huyết áp', N'MSD', N'Viên nén', 6000, '2031-04-20'),
(N'Bisoprolol 5mg', N'Chẹn Beta (Tim mạch, Huyết áp)', N'Merck', N'Viên nén', 4000, '2034-06-01'),
(N'Digoxin 0.25mg', N'Điều trị suy tim, rung nhĩ', N'GSK', N'Viên nén', 300, '2029-10-10'),
(N'Furosemide 40mg', N'Thuốc lợi tiểu', N'Sanofi', N'Viên nén', 5000, '2033-11-05'),
(N'Spironolactone 25mg', N'Lợi tiểu giữ Kali (Suy tim)', N'Pfizer', N'Viên nén', 1500, '2031-08-19'),
(N'Nitroglycerin 0.5mg', N'Giãn mạch (Ngậm dưới lưỡi cắt cơn đau thắt ngực)', N'Pfizer', N'Viên ngậm', 200, '2028-12-01'),
(N'Salbutamol 100mcg Inhaler', N'Giãn phế quản (Cắt cơn hen)', N'GSK', N'Bình xịt', 1000, '2030-09-14'),
(N'Budesonide/Formoterol (Symbicort)', N'Corticoid hít/Giãn phế quản (Dự phòng hen)', N'AstraZeneca', N'Bình hít bột khô', 800, '2031-02-15'),
(N'Tiotropium (Spiriva)', N'Giãn phế quản (Bệnh phổi tắc nghẽn mạn tính - COPD)', N'Boehringer', N'Bình xịt bột khô', 600, '2030-10-20'),
(N'Montelukast 10mg', N'Dự phòng hen phế quản', N'MSD', N'Viên nén', 1200, '2032-07-07'),
(N'Omeprazole 20mg', N'Ức chế bơm proton (Giảm axit dạ dày)', N'AstraZeneca', N'Viên nang', 9500, '2034-04-12'),
(N'Esomeprazole 40mg', N'Ức chế bơm proton (Trào ngược dạ dày)', N'AstraZeneca', N'Viên bao tan', 6000, '2033-12-30'),
(N'Domperidone 10mg', N'Chống nôn, điều trị đầy bụng', N'Janssen', N'Viên nén', 3000, '2031-06-18'),
(N'Loperamide 2mg', N'Điều trị tiêu chảy cấp', N'Janssen', N'Viên nang', 2000, '2032-09-01'),
(N'Hyoscine Butylbromide 10mg', N'Giảm co thắt dạ dày, ruột', N'Sanofi', N'Viên nén', 1500, '2030-11-25'),
(N'Berberin 100mg', N'Trị tiêu chảy, nhiễm khuẩn đường ruột', N'Mekophar', N'Viên bao đường', 5000, '2029-08-30'),
(N'Levothyroxine 100mcg', N'Điều trị suy giáp', N'Merck', N'Viên nén', 800, '2031-01-10'),
(N'Colchicine 1mg', N'Điều trị Gout cấp', N'Mekophar', N'Viên nén', 500, '2033-04-05'),
(N'Allopurinol 300mg', N'Hạ Acid Uric (Dự phòng Gout)', N'GSK', N'Viên nén', 2500, '2032-03-20'),

-- Khoa Ngoại & Cấp cứu (Phẫu thuật, Gây mê, Hồi sức)
(N'Propofol 1% 20ml', N'Thuốc gây mê tĩnh mạch', N'AstraZeneca', N'Ống tiêm', 500, '2029-01-15'),
(N'Sevoflurane 250ml', N'Thuốc gây mê đường hô hấp (bốc hơi)', N'AbbVie', N'Chai hít', 100, '2030-02-20'),
(N'Fentanyl 100mcg/2ml', N'Giảm đau Opioid (Hỗ trợ gây mê)', N'Janssen', N'Ống tiêm', 800, '2031-07-11'),
(N'Lidocaine 2% 2ml', N'Thuốc gây tê tại chỗ', N'VCP', N'Ống tiêm', 9000, '2033-05-01'),
(N'Ketamine 50mg/ml', N'Thuốc gây mê (Phân ly)', N'Pfizer', N'Lọ tiêm', 200, '2030-12-10'),
(N'Rocuronium 50mg/5ml', N'Thuốc giãn cơ (Phẫu thuật)', N'MSD', N'Lọ tiêm', 300, '2029-04-14'),
(N'Midazolam 5mg/ml', N'Thuốc tiền mê, an thần', N'Roche', N'Ống tiêm', 600, '2031-10-30'),
(N'Adrenaline 1mg/1ml (Epinephrine)', N'Cấp cứu sốc phản vệ, ngừng tim', N'VCP', N'Ống tiêm', 1000, '2029-03-01'),
(N'Norepinephrine 4mg/4ml', N'Thuốc vận mạch (Sốc nhiễm khuẩn)', N'VCP', N'Ống tiêm', 500, '2028-11-11'),
(N'Dopamine 40mg/ml', N'Thuốc vận mạch (Hồi sức)', N'VCP', N'Ống tiêm', 400, '2029-02-10'),
(N'Dobutamine 250mg', N'Thuốc vận mạch (Sốc tim)', N'VCP', N'Lọ tiêm', 300, '2029-05-20'),
(N'Atropine 0.25mg/ml', N'Cấp cứu tim mạch (nhịp chậm)', N'VCP', N'Ống tiêm', 1500, '2030-08-01'),
(N'Heparin 5000 IU/ml', N'Thuốc chống đông máu', N'Leo Pharma', N'Lọ tiêm', 700, '2031-03-25'),
(N'Ondansetron 4mg/2ml', N'Chống nôn (Sau phẫu thuật/Hóa trị)', N'GSK', N'Ống tiêm', 2000, '2032-11-15'),
(N'Povidone-Iodine 10%', N'Dung dịch sát khuẩn vết thương', N'Betadine', N'Chai 100ml', 4000, '2034-09-10'),
(N'Paracetamol 1g/100ml', N'Giảm đau (Dạng truyền tĩnh mạch)', N'B. Braun', N'Dung dịch truyền', 1000, '2030-06-06'),
(N'Cefazolin 1g', N'Kháng sinh dự phòng phẫu thuật', N'VCP', N'Lọ bột pha tiêm', 3000, '2031-12-01'),
(N'Vancomycin 1g', N'Kháng sinh (Tụ cầu kháng thuốc)', N'VCP', N'Lọ bột pha tiêm', 500, '2030-01-20'),
(N'Meropenem 1g', N'Kháng sinh phổ rộng (Nhiễm khuẩn nặng)', N'AstraZeneca', N'Lọ bột pha tiêm', 600, '2031-05-10'),
(N'Methylprednisolone 40mg', N'Corticoid (Kháng viêm mạnh)', N'Pfizer', N'Lọ bột pha tiêm', 2500, '2033-07-20'),
(N'Nước muối 0.9% (NaCl 0.9%) 500ml', N'Dung dịch truyền tĩnh mạch (Bù dịch)', N'B. Braun', N'Chai truyền', 9900, '2034-10-10'),
(N'Ringer Lactate 500ml', N'Dung dịch truyền (Bù điện giải)', N'B. Braun', N'Chai truyền', 9000, '2034-11-11'),
(N'Glucose 5% 500ml', N'Dung dịch truyền (Cung cấp năng lượng)', N'B. Braun', N'Chai truyền', 8000, '2034-08-08'),
(N'Dextrose 50% 50ml', N'Dung dịch tiêm (Hạ đường huyết cấp)', N'B. Braun', N'Ống tiêm', 1000, '2030-04-04'),

-- Khoa Nhi
(N'Hapacol 150mg (Paracetamol)', N'Hạ sốt, giảm đau cho trẻ em', N'Hau Giang Pharma', N'Gói bột sủi', 5000, '2030-03-01'),
(N'Amoxicillin 250mg/5ml (Hỗn dịch)', N'Kháng sinh (Dạng siro cho trẻ)', N'GSK', N'Chai bột pha', 1500, '2029-11-01'),
(N'Cefixime 100mg (Gói)', N'Kháng sinh (Dạng gói cho trẻ)', N'Hau Giang Pharma', N'Gói bột', 2000, '2031-01-20'),
(N'Salbutamol 2mg/5ml (Siro)', N'Giãn phế quản (Siro cho trẻ)', N'GSK', N'Chai siro', 800, '2030-02-10'),
(N'Ibuprofen 100mg/5ml (Hỗn dịch)', N'Hạ sốt, kháng viêm (Siro cho trẻ)', N'Abbott', N'Chai hỗn dịch', 1000, '2030-05-15'),
(N'Kẽm Gluconate 70mg (Siro)', N'Bổ sung kẽm (Tiêu chảy)', N'OPC Pharma', N'Chai siro', 1200, '2031-09-20'),
(N'Oresol (Hydrite)', N'Bù nước và điện giải (Tiêu chảy)', N'OPC Pharma', N'Gói bột', 9000, '2034-01-01'),
(N'Vitamin D3 400 IU (Aquadetrim)', N'Bổ sung Vitamin D3 cho trẻ sơ sinh', N'Polpharma', N'Lọ nhỏ giọt', 2000, '2030-10-10'),
(N'Prospan (Siro ho lá thường xuân)', N'Điều trị ho (Thảo dược)', N'Engelhard', N'Chai siro', 1800, '2031-03-10'),

-- Khoa Sản - Phụ khoa
(N'Acid Folic 5mg', N'Bổ sung cho phụ nữ mang thai (Ngừa dị tật)', N'OPC Pharma', N'Viên nén', 4000, '2033-06-15'),
(N'Sắt (II) Polymaltose (Ferup)', N'Bổ sung sắt (Thiếu máu)', N'S.Charoen', N'Ống uống 10ml', 3000, '2032-08-20'),
(N'Canxi/Vitamin D3 (Obimin)', N'Bổ sung Canxi cho phụ nữ mang thai', N'United Pharma', N'Viên nén', 2500, '2031-11-30'),
(N'Oxytocin 10 IU/ml', N'Kích thích co bóp tử cung (Hỗ trợ sinh)', N'Gedeon Richter', N'Ống tiêm', 500, '2028-10-01'),
(N'Magnesium Sulfate 15%', N'Dự phòng và điều trị tiền sản giật', N'VCP', N'Túi truyền', 200, '2029-07-20'),
(N'Misoprostol 200mcg', N'Hỗ trợ chấm dứt thai kỳ, dự phòng băng huyết', N'Pfizer', N'Viên nén', 300, '2030-09-01'),
(N'Nifedipine 20mg', N'Thuốc điều trị dọa sinh non', N'Bayer', N'Viên nén', 600, '2032-10-10'),
(N'Miconazole 2% (Gyno-Pevaryl)', N'Kem bôi trị nấm âm đạo', N'Janssen', N'Tuýp kem', 1000, '2031-04-15'),
(N'Clotrimazole 100mg', N'Viên đặt phụ khoa (Trị nấm)', N'Bayer', N'Viên đặt', 1500, '2032-05-20'),

-- Khoa Chuyên Khoa (Mắt, TMH, RHM, Da liễu)
(N'Xylometazoline 0.1%', N'Thuốc xịt mũi (Giảm nghẹt mũi)', N'Novartis', N'Lọ xịt mũi', 3000, '2031-07-01'),
(N'Nước muối biển (Sterimar)', N'Dung dịch vệ sinh mũi', N'Sofibel', N'Bình xịt', 4000, '2033-01-20'),
(N'Augmentin 1g (Amoxicillin/Clavulanate)', N'Kháng sinh (Viêm xoang, Viêm họng)', N'GSK', N'Viên bọc film', 2000, '2030-11-10'),
(N'Cefuroxime 500mg', N'Kháng sinh (Viêm họng, Viêm amidan)', N'GSK', N'Viên bọc film', 1800, '2031-02-28'),
(N'Alpha Choay (Chymotrypsin)', N'Kháng viêm, giảm phù nề (Sau phẫu thuật)', N'Sanofi', N'Viên nén', 3500, '2032-06-10'),
(N'Tobramycin 0.3% (Tobrex)', N'Thuốc nhỏ mắt (Kháng sinh)', N'Alcon', N'Lọ nhỏ mắt', 1000, '2029-08-01'),
(N'Hypromellose (Nước mắt nhân tạo)', N'Giảm khô mắt', N'Santen', N'Lọ nhỏ giọt', 5000, '2031-09-15'),
(N'Natri Clorid 0.9% (Nhỏ mắt)', N'Rửa mắt, giảm kích ứng', N'V.Rohto', N'Lọ nhỏ mắt', 8000, '2033-04-01'),
(N'Timolol 0.5%', N'Thuốc nhỏ mắt (Điều trị Glocom)', N'Santen', N'Lọ nhỏ giọt', 300, '2030-07-20'),
(N'Ciprofloxacin 0.3% (Mỡ tra mắt)', N'Mỡ kháng sinh tra mắt', N'VCP', N'Tuýp mỡ', 500, '2029-10-05'),
(N'Loratadine 10mg', N'Kháng histamin (Chống dị ứng, mề đay)', N'Merck', N'Viên nén', 6000, '2034-03-01'),
(N'Hydrocortisone 1% Cream', N'Kem bôi (Viêm da, chàm, dị ứng)', N'Stiefel', N'Tuýp kem', 1500, '2030-11-20'),
(N'Ketoconazole 2% (Nizoral)', N'Dầu gội trị nấm da đầu', N'Janssen', N'Chai', 800, '2032-01-30'),
(N'Acyclovir 5% Cream', N'Kem bôi (Trị Herpes, zona)', N'GSK', N'Tuýp kem', 700, '2031-06-14'),
(N'Terbinafine 1% Cream', N'Kem bôi (Trị nấm lang ben, hắc lào)', N'Novartis', N'Tuýp kem', 1000, '2032-09-10'),
(N'Calcipotriol Cream', N'Kem bôi (Điều trị vảy nến)', N'Leo Pharma', N'Tuýp kem', 150, '2030-04-18'),
(N'Isotretinoin 20mg', N'Thuốc uống trị mụn trứng cá nặng', N'Roche', N'Viên nang mềm', 400, '2031-08-22'),
(N'Rodogyl (Spiramycin/Metronidazole)', N'Kháng sinh (Nhiễm khuẩn răng miệng)', N'Sanofi', N'Viên nén', 1200, '2032-12-01'),
(N'Chlorhexidine 0.2%', N'Dung dịch súc miệng (Sát khuẩn)', N'Kin', N'Chai', 2000, '2033-05-10'),

-- Khoa Thận, Ung bướu, Thần kinh
(N'Erythropoietin (EPO) 4000 IU', N'Kích thích tạo hồng cầu (Suy thận)', N'Roche', N'Bơm tiêm', 100, '2029-01-25'),
(N'Sắt (III) Sucrose (Venofer)', N'Bổ sung sắt (Tiêm tĩnh mạch)', N'Vifor Pharma', N'Ống tiêm', 200, '2030-03-30'),
(N'Paclitaxel 100mg/16.7ml', N'Hóa trị ung thư', N'Bristol Myers Squibb', N'Lọ truyền', 60, '2028-11-01'),
(N'Cisplatin 50mg', N'Hóa trị ung thư', N'Pfizer', N'Lọ bột tiêm', 70, '2029-05-10'),
(N'Tamoxifen 20mg', N'Điều trị ung thư vú (Nội tiết)', N'AstraZeneca', N'Viên nén', 500, '2032-08-15'),
(N'Filgrastim 300mcg', N'Kích thích tăng bạch cầu (Sau hóa trị)', N'Amgen', N'Bơm tiêm', 80, '2029-09-20'),
(N'Gabapentin 300mg', N'Điều trị đau thần kinh, động kinh', N'Pfizer', N'Viên nang', 1500, '2033-10-30'),
(N'Paroxetine 20mg', N'Thuốc chống trầm cảm (SSRI)', N'GSK', N'Viên nén', 600, '2032-04-20'),
(N'Olanzapine 10mg', N'Thuốc chống loạn thần', N'Eli Lilly', N'Viên nén', 400, '2031-11-11'),
(N'Levodopa/Carbidopa 250mg/25mg', N'Điều trị Parkinson', N'MSD', N'Viên nén', 300, '2030-12-25'),

-- Khoa Dược, Dinh dưỡng & Khác (OTC, Vắc xin)
(N'Vitamin C 1000mg', N'Tăng cường miễn dịch', N'Bayer', N'Viên sủi', 4000, '2031-05-01'),
(N'Paracetamol 500mg (Dạng sủi)', N'Giảm đau, hạ sốt (Dạng sủi)', N'UPSA', N'Viên sủi', 3000, '2032-07-15'),
(N'Vaccine Cúm (Vaxigrip Tetra)', N'Phòng ngừa cúm mùa', N'Sanofi', N'Ống tiêm nạp sẵn', 1000, '2029-06-01'),
(N'Vaccine Viêm gan B (Engerix-B)', N'Phòng ngừa Viêm gan B', N'GSK', N'Ống tiêm', 800, '2030-09-01'),
(N'Vitamin B Complex (B1, B6, B12)', N'Bổ sung Vitamin nhóm B', N'Mekophar', N'Viên bao đường', 5000, '2032-11-20'),
(N'Canxi Sandoz 500mg', N'Bổ sung Canxi (Dạng sủi)', N'Sandoz', N'Viên sủi', 2000, '2031-08-10'),
(N'Enterogermina 5ml', N'Men vi sinh (Rối loạn tiêu hóa)', N'Sanofi', N'Ống uống', 4000, '2030-07-30'),
(N'Smecta (Diosmectite)', N'Điều trị tiêu chảy', N'Ipsen', N'Gói bột', 3000, '2032-04-01'),
(N'Panadol Extra 500mg/65mg', N'Giảm đau, hạ sốt (Có Caffeine)', N'GSK', N'Viên nén', 5000, '2033-03-15'),
(N'Glucosamine Sulfate 1500mg', N'Hỗ trợ điều trị thoái hóa khớp', N'Blackmores', N'Viên nén', 1000, '2031-10-10'),
(N'Ginkgo Biloba 120mg', N'Hỗ trợ tuần hoàn não', N'Traphaco', N'Viên bọc film', 1500, '2032-02-20'),

-- Khoa Chẩn đoán Hình ảnh & Xét nghiệm (Thuốc chuyên dụng)
(N'Barit Sulfate (Bột pha)', N'Chất cản quang đường tiêu hóa (X-quang)', N'Guerbet', N'Gói bột', 100, '2030-12-01'),
(N'Iopamidol (Iopamiro 300)', N'Chất cản quang (Tiêm tĩnh mạch cho CT/MRI)', N'Bracco', N'Lọ tiêm', 200, '2031-01-01'),
(N'PPD (Tuberculin)', N'Thuốc thử (Test Mantoux - Lao)', N'Sanofi', N'Lọ tiêm', 50, '2028-10-01');
GO

---------------------------------------------------------------------
-- 4. QUẢN LÝ NGƯỜI DÙNG, BÁC SĨ, BỆNH NHÂN
---------------------------------------------------------------------

--- Procedure Thêm Tài khoản Người dùng (user_account)
CREATE PROCEDURE InsertUser
    @Password VARCHAR(255),
    @FullName NVARCHAR(100),
    @Dob DATE,
    @Sex NVARCHAR(10),
    @Phone VARCHAR(15),
    @Email VARCHAR(255),
    @Address NVARCHAR(255),
    @Status NVARCHAR(20) = N'Hoạt động',
    @Role NVARCHAR(20)
AS
BEGIN
    IF @Password IS NULL OR @Password = '' OR
       @FullName IS NULL OR @FullName = '' OR
       @Phone IS NULL OR @Phone = '' OR
       @Email IS NULL OR @Email = '' OR
       @Role IS NULL OR @Role = ''
    BEGIN
        RAISERROR(N'Các trường bắt buộc (Password, FullName, Phone, Email, Role) không được để trống.', 16, 1);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM user_account WHERE phone = @Phone)
    BEGIN
        RAISERROR(N'Số điện thoại này đã được sử dụng.', 16, 1);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM user_account WHERE email = @Email)
    BEGIN
        RAISERROR(N'Email này đã được sử dụng.', 16, 1);
        RETURN;
    END
    IF LEN(@Password) < 8
    BEGIN
        RAISERROR(N'Mật khẩu phải có ít nhất 8 ký tự.', 16, 1); RETURN;
    END
    IF @Password NOT LIKE '%[a-z]%'
    BEGIN
        RAISERROR(N'Mật khẩu phải chứa chữ thường.', 16, 1); RETURN;
    END
    IF @Password NOT LIKE '%[A-Z]%'
    BEGIN
        RAISERROR(N'Mật khẩu phải chứa chữ hoa.', 16, 1); RETURN;
    END
    IF @Password NOT LIKE '%[0-9]%'
    BEGIN
        RAISERROR(N'Mật khẩu phải chứa số.', 16, 1); RETURN;
    END
    IF @Password LIKE '%[a-zA-Z0-9]%' AND @Password NOT LIKE '%[^a-zA-Z0-9]%'
    BEGIN
        RAISERROR(N'Mật khẩu phải chứa ký tự đặc biệt (ví dụ: @, !, #).', 16, 1); RETURN;
    END
    -- Chỉ Bệnh nhân (Patient) mới lưu địa chỉ nhà riêng.
    -- Các vai trò khác (Doctor, Admin...) địa chỉ là NULL (hoặc địa chỉ làm việc).
    IF @Role != N'Patient'
    BEGIN
        SET @Address = NULL; 
    END

    --- 6. INSERT
    INSERT INTO user_account (password, full_name, dob, sex, phone, email, address, status, role)
    VALUES (@Password, @FullName, @Dob, @Sex, @Phone, @Email, @Address, @Status, @Role);
END
GO

--- Insert 
--- Bác Sĩ
--- Khoa 1: Nội tổng quát (4 Bác sĩ)
EXEC InsertUser 'UserAn1975@', N'BS. Nguyễn Văn An', '1975-05-10', N'Nam', '0912345601', 'nguyenvanan@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Binh1980@', N'BS. Trần Thị Bình', '1980-11-20', N'Nữ', '0334567801', 'tranthibinh@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Cuong1982@', N'BS. Lê Văn Cường', '1982-01-30', N'Nam', '0987654301', 'levancuong@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserDung1985@', N'BS. Phạm Thị Dung', '1985-07-15', N'Nữ', '0365432101', 'phamthidung@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 2: Ngoại tổng hợp (4 Bác sĩ)
EXEC InsertUser 'UserDung1976@', N'BS. Vũ Hùng Dũng', '1976-03-12', N'Nam', '0912345602', 'vuhungdung@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserLan1981@', N'BS. Hoàng Thị Lan', '1981-09-01', N'Nữ', '0334567802', 'hoangthilan@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Tuan1983@', N'BS. Đỗ Minh Tuấn', '1983-02-18', N'Nam', '0987654302', 'dominhuan@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserMy1986@', N'BS. Phan Thảo My', '1986-11-25', N'Nữ', '0365432102', 'phanthaomy@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 3: Nhi (4 Bác sĩ)
EXEC InsertUser 'Tung1977@', N'BS. Bùi Thanh Tùng', '1977-06-05', N'Nam', '0912345603', 'buithanhtung@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserHa1982@', N'BS. Ngô Thị Thu Hà', '1982-12-11', N'Nữ', '0334567803', 'ngothithuha@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserBao1984@', N'BS. Đặng Quốc Bảo', '1984-04-22', N'Nam', '0987654303', 'dangquocbao@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserNhi1987@', N'BS. Lương Yến Nhi', '1987-08-30', N'Nữ', '0365432103', 'luongyennhi@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 4: Sản - Phụ khoa (4 Bác sĩ)
EXEC InsertUser 'Manh1978@', N'BS. Trịnh Văn Mạnh', '1978-08-14', N'Nam', '0912345604', 'trinhvanmanh@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserChi1983@', N'BS. Võ Thị Kim Chi', '1983-10-02', N'Nữ', '0334567804', 'vothikimchi@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Kiet1985@', N'BS. Hà Tuấn Kiệt', '1985-05-19', N'Nam', '0987654304', 'hatuanakiet@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Thuy1988@', N'BS. Mai Phương Thúy', '1988-12-07', N'Nữ', '0365432104', 'maiphuongthuy@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 5: Tai - Mũi - Họng (4 Bác sĩ)
EXEC InsertUser 'Hieu1979@', N'BS. Dương Minh Hiếu', '1979-11-23', N'Nam', '0912345605', 'duongminhhieu@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Quynh1984@', N'BS. Chu Thị Quỳnh', '1984-07-08', N'Nữ', '0334567805', 'chuthiquynh@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Trung1986@', N'BS. Hồ Văn Trung', '1986-09-15', N'Nam', '0987654305', 'hovantrung@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Huong1989@', N'BS. Đinh Lan Hương', '1989-02-03', N'Nữ', '0365432105', 'dinhlanhuong@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 6: Mắt (3 Bác sĩ)
EXEC InsertUser 'UserAnh1980@', N'BS. Mạc Tuấn Anh', '1980-04-10', N'Nam', '0912345606', 'mactuananh@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserMai1985@', N'BS. Kiều Thị Mai', '1985-08-16', N'Nữ', '0334567806', 'kieuthimai@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Sang1987@', N'BS. Lâm Quang Sáng', '1987-10-28', N'Nam', '0987654306', 'lamquangsang@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 7: Răng - Hàm - Mặt (3 Bác sĩ)
EXEC InsertUser 'UserBach1981@', N'BS. Tôn Thất Bách', '1981-07-17', N'Nam', '0912345607', 'tonthatbach@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Nguyet1986@', N'BS. Tạ Minh Nguyệt', '1986-05-21', N'Nữ', '0334567807', 'taminhnguyet@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserLong1988@', N'BS. Quách Hoàng Long', '1988-11-09', N'Nam', '0987654307', 'quachhoanglong@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 8: Da liễu (3 Bác sĩ)
EXEC InsertUser 'Thuy1982@', N'BS. Uông Thu Thủy', '1982-09-02', N'Nữ', '0912345608', 'uongthuthuy@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserNam1987@', N'BS. Trương Hoàng Nam', '1987-03-27', N'Nam', '0334567808', 'truonghoangnam@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Trang1989@', N'BS. Đoàn Kiều Trang', '1989-06-14', N'Nữ', '0987654308', 'doankieutrang@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 9: Tim mạch (3 Bác sĩ)
EXEC InsertUser 'UserDuc1983@', N'BS. Tô Văn Đức', '1983-11-03', N'Nam', '0912345609', 'tovanduc@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Thanh1988@', N'BS. La Thị Thanh', '1988-01-08', N'Nữ', '0334567809', 'lathithanh@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserHai1990@', N'BS. Giáp Văn Hải', '1990-04-17', N'Nam', '0987654309', 'giapvanhai@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 10: Hô hấp (3 Bác sĩ)
EXEC InsertUser 'UserDat1984@', N'BS. Hứa Minh Đạt', '1984-02-13', N'Nam', '0912345610', 'huaminhdat@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserMai1989@', N'BS. Phùng Thanh Mai', '1989-05-30', N'Nữ', '0334567810', 'phungthanhmai@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserDung1991@', N'BS. Khổng Tiến Dũng', '1991-07-22', N'Nam', '0987654310', 'khongtiendung@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 11: Cấp cứu (3 Bác sĩ)
EXEC InsertUser 'Nghia1985@', N'BS. Thân Trọng Nghĩa', '1985-06-09', N'Nam', '0912345611', 'thantrongnghia@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserLoan1990@', N'BS. Lại Thị Loan', '1990-09-07', N'Nữ', '0334567811', 'laithiloan@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserTai1992@', N'BS. Lý Văn Tài', '1992-01-24', N'Nam', '0987654311', 'lyvantai@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 12: Xét nghiệm (3 Bác sĩ)
EXEC InsertUser 'UserKhai1986@', N'BS. Vương Tuấn Khải', '1986-10-18', N'Nam', '0912345612', 'vuongtuankhai@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Nguyet1991@', N'BS. Diệp Ánh Nguyệt', '1991-02-05', N'Nữ', '0334567812', 'diepanhnguyet@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserLam1993@', N'BS. Cù Hoàng Lâm', '1993-05-13', N'Nam', '0987654312', 'cuhoanglam@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 13: Chẩn đoán hình ảnh (3 Bác sĩ)
EXEC InsertUser 'Khanh1987@', N'BS. Bạch Công Khanh', '1987-12-29', N'Nam', '0912345613', 'bachcongkhanh@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserHong1992@', N'BS. Tăng Ánh Hồng', '1992-03-08', N'Nữ', '0334567813', 'tanganhhong@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Vinh1994@', N'BS. Nhan Phúc Vinh', '1994-06-20', N'Nam', '0987654313', 'nhanphucvinh@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 14: Dược (3 Bác sĩ/Dược sĩ cao cấp)
EXEC InsertUser 'UserBao1988@', N'DS. Trần Ngọc Bảo', '1988-08-01', N'Nam', '0912345614', 'tranngocbao@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserVy1993@', N'DS. Trịnh Thúy Vy', '1993-09-10', N'Nữ', '0334567814', 'trinhthuyvy@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'UserThai1995@', N'DS. Sầm Quốc Thái', '1995-10-31', N'Nam', '0987654314', 'samquocthai@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- Khoa 15: Dinh dưỡng (3 Bác sĩ)
EXEC InsertUser 'UserHung1989@', N'BS. Đàm Vĩnh Hưng', '1989-10-04', N'Nam', '0912345615', 'damvinhhung@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Huong1994@', N'BS. Hồ Quỳnh Hương', '1994-11-16', N'Nữ', '0334567815', 'hoquynhhuong@gmail.com', NULL, N'Hoạt động', N'Doctor';
EXEC InsertUser 'Phong1996@', N'BS. Âu Dương Chấn Phong', '1996-01-01', N'Nam', '0987654315', 'auduongchanphong@gmail.com', NULL, N'Hoạt động', N'Doctor';

--- KTV
EXEC InsertUser 'UserHung1990@', N'KTV. Nguyễn Văn Hùng', '1990-01-01', N'Nam', '0920000001', 'nguyenvanhung.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserMai1992@', N'KTV. Trần Thị Mai', '1992-02-02', N'Nữ', '0320000002', 'tranthimai.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Tuan1995@', N'KTV. Lê Văn Tuấn', '1995-03-03', N'Nam', '0920000003', 'levantuan.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserLan1993@', N'KTV. Phạm Thị Lan', '1993-04-04', N'Nữ', '0320000004', 'phamthilan.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserDuc1991@', N'KTV. Vũ Minh Đức', '1991-05-05', N'Nam', '0920000005', 'vuminhduc.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserThu1994@', N'KTV. Hoàng Thị Thu', '1994-06-06', N'Nữ', '0320000006', 'hoangthithu.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Binh1996@', N'KTV. Đỗ Văn Bình', '1996-07-07', N'Nam', '0920000007', 'dovanbinh.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserHa1990@', N'KTV. Đặng Thu Hà', '1990-08-08', N'Nữ', '0320000008', 'dangthuha.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Tuan1993@', N'KTV. Ngô Quốc Tuấn', '1993-09-09', N'Nam', '0920000009', 'ngquoctuan.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Oanh1995@', N'KTV. Bùi Yến Oanh', '1995-10-10', N'Nữ', '0320000010', 'buyenoanh.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Hoang1992@', N'KTV. Tạ Minh Hoàng', '1992-11-11', N'Nam', '0920000011', 'taminhhoang.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserKim1994@', N'KTV. Lương Thị Kim', '1994-12-12', N'Nữ', '0320000012', 'luongthikim.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'UserDung1990@', N'KTV. Phan Anh Dũng', '1990-01-13', N'Nam', '0920000013', 'phananhdung.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Linh1996@', N'KTV. Hà Mỹ Linh', '1996-02-14', N'Nữ', '0320000014', 'hamylinh.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';
EXEC InsertUser 'Viet1991@', N'KTV. Trịnh Quốc Việt', '1991-03-15', N'Nam', '0920000015', 'trinhquocviet.ktv@gmail.com', NULL, N'Hoạt động', N'Lab Technician';

--- Cashier
EXEC InsertUser 'Hang1995@', N'Nguyễn Thị Thu Hằng', '1995-03-10', N'Nữ', '0930000001', 'nguyenthithuhang.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';
EXEC InsertUser 'UserTai1992@', N'Lê Văn Tài', '1992-07-15', N'Nam', '0330000002', 'levantai.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';
EXEC InsertUser 'UserAnh1998@', N'Trần Ngọc Ánh', '1998-11-20', N'Nữ', '0930000003', 'tranngocanh.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';
EXEC InsertUser 'UserDuc1990@', N'Phạm Minh Đức', '1990-05-01', N'Nam', '0330000004', 'phamminhduc.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';
EXEC InsertUser 'Trang1997@', N'Bùi Thu Trang', '1997-09-08', N'Nữ', '0930000005', 'buithutrang.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';
EXEC InsertUser 'UserDung1988@', N'Vũ Tiến Dũng', '1988-12-14', N'Nam', '0330000006', 'vutiendung.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';
EXEC InsertUser 'UserLe1994@', N'Đặng Mỹ Lệ', '1994-06-22', N'Nữ', '0930000007', 'dangmyle.cash@gmail.com', NULL, N'Hoạt động', N'Cashier';

--- Receptionist
EXEC InsertUser 'UserAnh1996@', N'Hoàng Thị Lan Anh', '1996-02-18', N'Nữ', '0940000001', 'hoangthilananh.rec@gmail.com', NULL, N'Hoạt động', N'Receptionist';
EXEC InsertUser 'Minh1993@', N'Nguyễn Tuấn Minh', '1993-08-25', N'Nam', '0340000002', 'nguyentuanminh.rec@gmail.com', NULL, N'Hoạt động', N'Receptionist';
EXEC InsertUser 'Oanh1999@', N'Lê Kiều Oanh', '1999-10-05', N'Nữ', '0940000003', 'lekieuoanh.rec@gmail.com', NULL, N'Hoạt động', N'Receptionist';
EXEC InsertUser 'Quang1995@', N'Trịnh Đình Quang', '1995-04-30', N'Nam', '0340000004', 'trinhdinhquang.rec@gmail.com', NULL, N'Hoạt động', N'Receptionist';
EXEC InsertUser 'UserMai1997@', N'Vũ Ngọc Mai', '1997-01-12', N'Nữ', '0940000005', 'vungocmai.rec@gmail.com', NULL, N'Hoạt động', N'Receptionist';

--- Security
EXEC InsertUser 'Hung1980@', N'Trần Văn Hùng', '1980-06-19', N'Nam', '0950000001', 'tranvanhung.sec@gmail.com', NULL, N'Hoạt động', N'Security';
EXEC InsertUser 'UserPao1985@', N'Lý A Páo', '1985-11-09', N'Nam', '0350000002', 'lyaopao.sec@gmail.com', NULL, N'Hoạt động', N'Security';
EXEC InsertUser 'UserTai1990@', N'Bùi Tấn Tài', '1990-07-28', N'Nam', '0950000003', 'buitantai.sec@gmail.com', NULL, N'Hoạt động', N'Security';

--- Bệnh nhân
EXEC InsertUser 'UserAn1990@', N'Nguyễn Văn An', '1990-03-15', N'Nam', '0915000001', 'nguyenvanan1990@gmail.com', N'Số 10, Đường Nguyễn Trãi, Thanh Xuân, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'Binh1985@', N'Trần Thị Bình', '1985-07-20', N'Nữ', '0315000002', 'tranthibinh1985@gmail.com', N'Số 25, Đường Lê Lợi, Quận 1, TP. Hồ Chí Minh', N'Hoạt động', N'Patient';
EXEC InsertUser 'Cuong1978@', N'Lê Văn Cường', '1978-11-02', N'Nam', '0915000003', 'levancuong1978@gmail.com', N'Số 42, Đường Trần Hưng Đạo, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserDung1995@', N'Phạm Thị Dung', '1995-01-10', N'Nữ', '0315000004', 'phamthidung1995@gmail.com', N'Số 115, Đường Hai Bà Trưng, Quận 3, TP. Hồ Chí Minh', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserHai1982@', N'Vũ Văn Hải', '1982-09-05', N'Nam', '0915000005', 'vuvanhai1982@gmail.com', N'Số 78, Đường Ngô Quyền, Hải Châu, Đà Nẵng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserHoa1998@', N'Hoàng Thị Hoa', '1998-04-12', N'Nữ', '0315000006', 'hoangthihoa1998@gmail.com', N'Số 30, Đường Hùng Vương, Ninh Kiều, Cần Thơ', N'Hoạt động', N'Patient';
EXEC InsertUser 'Kien1992@', N'Đỗ Trung Kiên', '1992-06-25', N'Nam', '0915000007', 'dotrungkien1992@gmail.com', N'Số 19, Ngõ 100, Cầu Giấy, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserLinh1988@', N'Đặng Thùy Linh', '1988-12-30', N'Nữ', '0315000008', 'dangthuylinh1988@gmail.com', N'Số 55, Đường Nguyễn Văn Cừ, Long Biên, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'Minh1970@', N'Bùi Quang Minh', '1970-02-18', N'Nam', '0915000009', 'buiquangminh1970@gmail.com', N'Số 88, Đường Pasteur, Quận 1, TP. Hồ Chí Minh', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserNga1997@', N'Ngô Thị Nga', '1997-10-08', N'Nữ', '0315000010', 'ngothinga1997@gmail.com', N'Số 22, Đường 3/2, Quận 10, TP. Hồ Chí Minh', N'Hoạt động', N'Patient';
EXEC InsertUser 'Phong1983@', N'Lý Văn Phong', '1983-05-29', N'Nam', '0915000011', 'lyvanphong1983@gmail.com', N'Số 41, Đường Lê Duẩn, Hải Châu, Đà Nẵng', N'Hoạt động', N'Patient';
EXEC InsertUser 'Quynh1993@', N'Hà Thị Quỳnh', '1993-08-14', N'Nữ', '0315000012', 'hathiquynh1993@gmail.com', N'Số 67, Đường Quang Trung, Gò Vấp, TP. Hồ Chí Minh', N'Hoạt động', N'Patient';
EXEC InsertUser 'Son1989@', N'Trịnh Văn Sơn', '1989-04-03', N'Nam', '0915000013', 'trinhvanson1989@gmail.com', N'Số 5, Đường Láng, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'Thao1991@', N'Võ Phương Thảo', '1991-07-22', N'Nữ', '0315000014', 'vophuongthao1991@gmail.com', N'Số 33, Đường Nguyễn Huệ, Quận 1, TP. Hồ Chí Minh', N'Hoạt động', N'Patient';
EXEC InsertUser 'Tuan1986@', N'Hoàng Anh Tuấn', '1986-10-17', N'Nam', '0915000015', 'hoanganhtuan1986@gmail.com', N'Số 90, Đường Tây Sơn, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserUy1999@', N'Trần Mỹ Uyên', '1999-03-01', N'Nữ', '0315000016', 'tranmyuyen1999@gmail.com', N'Số 12, Đường Phạm Văn Đồng, Cầu Giấy, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserViet1975@', N'Ngô Thanh Việt', '1975-06-19', N'Nam', '0915000017', 'ngothanhviet1975@gmail.com', N'Số 200, Đường Nguyễn Thị Minh Khai, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserXuan1981@', N'Hồ Thị Xuân', '1981-08-08', N'Nữ', '0315000018', 'hothixuan1981@gmail.com', N'Số 15, Đường Lý Thường Kiệt, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserYen2000@', N'Phan Hoàng Yến', '2000-12-12', N'Nữ', '0915000019', 'phanhoangyen2000@gmail.com', N'Số 5, Đường Trần Phú, Hà Đông, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserAnh1987@', N'Ngô Tuấn Anh', '1987-02-28', N'Nam', '0315000020', 'ngotuananh1987@gmail.com', N'Số 101, Đường Võ Thị Sáu, Quận 3, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserBao1994@', N'Lê Quốc Bảo', '1994-05-14', N'Nam', '0915000021', 'lequocbao1994@gmail.com', N'Số 20, Đường Điện Biên Phủ, Bình Thạnh, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserChau1984@', N'Nguyễn Ngọc Châu', '1984-09-21', N'Nữ', '0315000022', 'nguyenngocchau1984@gmail.com', N'Số 30, Đường Phan Bội Châu, Hồng Bàng, Hải Phòng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserDat1996@', N'Trần Tiến Đạt', '1996-01-07', N'Nam', '0915000023', 'trantiendat1996@gmail.com', N'Số 44, Đường Lê Thánh Tôn, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserGiang1980@', N'Vũ Thu Giang', '1980-04-16', N'Nữ', '0315000024', 'vuthugiang1980@gmail.com', N'Số 5, Ngõ 10, Lạc Long Quân, Tây Hồ, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'Hieu1977@', N'Phạm Trung Hiếu', '1977-11-23', N'Nam', '0915000025', 'phamtrunghieu1977@gmail.com', N'Số 11, Đường Trần Quang Khải, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserKhanh1990@', N'Đinh Thị Khánh', '1990-08-01', N'Nữ', '0315000026', 'dinhthikhanh1990@gmail.com', N'Số 18, Đường Nguyễn Chí Thanh, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserLong1986@', N'Trần Hùng Long', '1986-03-10', N'Nam', '0915000027', 'tranhunglong1986@gmail.com', N'Số 7, Đường Tôn Đức Thắng, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserMy1998@', N'Lê Thị Trà My', '1998-10-15', N'Nữ', '0315000028', 'lethitramy1998@gmail.com', N'Số 92, Đường Nguyễn Hữu Cảnh, Bình Thạnh, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserNam1983@', N'Nguyễn Hoài Nam', '1983-12-05', N'Nam', '0915000029', 'nguyenhoainam1983@gmail.com', N'Số 15, Đường Cầu Giấy, Cầu Giấy, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserOanh1995@', N'Phạm Thị Oanh', '1995-02-20', N'Nữ', '0315000030', 'phamthioanh1995@gmail.com', N'Số 28, Đường Bạch Đằng, Hải Châu, Đà Nẵng', N'Hoạt động', N'Patient';
EXEC InsertUser 'Phuc1976@', N'Trần Minh Phúc', '1976-06-06', N'Nam', '0915000031', 'tranminhphuc1976@gmail.com', N'Số 120, Đường Nguyễn Du, Hai Bà Trưng, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserQuyen1987@', N'Đỗ Thị Quyên', '1987-09-11', N'Nữ', '0315000032', 'dothiquyen1987@gmail.com', N'Số 10, Đường Võ Văn Tần, Quận 3, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTam1994@', N'Lê Minh Tâm', '1994-01-01', N'Nam', '0915000033', 'leminhtam1994@gmail.com', N'Số 35, Đường Nguyễn Văn Linh, Ninh Kiều, Cần Thơ', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserThu1989@', N'Nguyễn Thị Thu', '1989-05-18', N'Nữ', '0315000034', 'nguyenthithu1989@gmail.com', N'Số 45, Đường Kim Mã, Ba Đình, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserHung1981@', N'Hoàng Việt Hùng', '1981-07-30', N'Nam', '0915000035', 'hoangviethung1981@gmail.com', N'Số 108, Đường Trần Duy Hưng, Cầu Giấy, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserVan1996@', N'Đinh Thị Vân', '1996-10-25', N'Nữ', '0315000036', 'dinhthivan1996@gmail.com', N'Số 50, Đường Sư Vạn Hạnh, Quận 10, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserVu1980@', N'Nguyễn Thế Vũ', '1980-02-14', N'Nam', '0915000037', 'nguyenthevu1980@gmail.com', N'Số 19, Đường Lạch Tray, Ngô Quyền, Hải Phòng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserYen1985@', N'Trần Thị Yến', '1985-06-20', N'Nữ', '0315000038', 'tranthiyen1985@gmail.com', N'Số 21, Đường Bà Triệu, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserAn1992@', N'Hoàng Tuấn An', '1992-09-09', N'Nam', '0915000039', 'hoangtuanan1992@gmail.com', N'Số 77, Đường Nguyễn Văn Cừ, Quận 5, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserBich1997@', N'Nguyễn Thúy Bích', '1997-12-15', N'Nữ', '0315000040', 'nguyenthuybich1997@gmail.com', N'Số 8, Đường Xã Đàn, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserCong1988@', N'Vũ Văn Công', '1988-01-28', N'Nam', '0915000041', 'vuvancong1988@gmail.com', N'Số 14, Đường Phan Chu Trinh, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserDuyen1991@', N'Lê Thị Duyên', '1991-03-12', N'Nữ', '0315000042', 'lethiduyen1991@gmail.com', N'Số 29, Đường CMT8, Quận 10, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserGia1999@', N'Phạm Hữu Gia', '1999-07-07', N'Nam', '0915000043', 'phamhuugia1999@gmail.com', N'Số 11, Đường Lê Lai, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserHuong1982@', N'Trần Thu Hương', '1982-10-20', N'Nữ', '0315000044', 'tranthuhuong1982@gmail.com', N'Số 56, Đường Nguyễn Lương Bằng, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserKhoi1979@', N'Nguyễn Minh Khôi', '1979-11-11', N'Nam', '0915000045', 'nguyenminhkhoi1979@gmail.com', N'Số 1, Đường Đồng Khởi, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserLien1984@', N'Bùi Thị Liên', '1984-04-05', N'Nữ', '0315000046', 'buithilien1984@gmail.com', N'Số 23, Đường Láng Hạ, Ba Đình, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserManh1993@', N'Phạm Văn Mạnh', '1993-08-19', N'Nam', '0915000047', 'phamvanmanh1993@gmail.com', N'Số 48, Đường An Dương Vương, Quận 5, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserNhung1998@', N'Vũ Hồng Nhung', '1998-12-24', N'Nữ', '0315000048', 'vuhongnhung1998@gmail.com', N'Số 60, Đường Cát Linh, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserPhat1987@', N'Lê Tấn Phát', '1987-01-30', N'Nam', '0915000049', 'letanphat1987@gmail.com', N'Số 72, Đường Trần Bình Trọng, Quận 5, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserQuynh1992@', N'Trần Thu Quỳnh', '1992-06-02', N'Nữ', '0315000050', 'tranthuquynh1992@gmail.com', N'Số 80, Đường Hàng Bông, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTai1981@', N'Nguyễn Công Tài', '1981-05-15', N'Nam', '0915000051', 'nguyencongtai1981@gmail.com', N'Số 11, Đường 30/4, Ninh Kiều, Cần Thơ', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTram1986@', N'Mai Thanh Trâm', '1986-09-01', N'Nữ', '0315000052', 'maithanhtram1986@gmail.com', N'Số 24, Đường Điện Biên Phủ, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTri1990@', N'Lê Minh Trí', '1990-11-10', N'Nam', '0915000053', 'leminhtri1990@gmail.com', N'Số 15, Đường Phạm Ngọc Thạch, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTrang1983@', N'Nguyễn Huyền Trang', '1983-02-25', N'Nữ', '0315000054', 'nguyenhuyentrang1983@gmail.com', N'Số 3, Đường Nam Kỳ Khởi Nghĩa, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTrung1977@', N'Phan Văn Trung', '1977-07-12', N'Nam', '0915000055', 'phanvantrung1977@gmail.com', N'Số 102, Đường Lê Văn Sỹ, Phú Nhuận, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTuyen1994@', N'Đỗ Thị Tuyền', '1994-10-05', N'Nữ', '0315000056', 'dothituyen1994@gmail.com', N'Số 66, Đường Hai Bà Trưng, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTung1985@', N'Đào Thanh Tùng', '1985-01-20', N'Nam', '0915000057', 'daothanhtung1985@gmail.com', N'Số 1, Đường Bà Huyện Thanh Quan, Quận 3, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserThuy1991@', N'Trần Thị Thúy', '1991-03-30', N'Nữ', '0315000058', 'tranthithuy1991@gmail.com', N'Số 18, Đường Tôn Thất Tùng, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserVinh1988@', N'Nguyễn Quang Vinh', '1988-08-18', N'Nam', '0915000059', 'nguyenquangvinh1988@gmail.com', N'Số 29, Đường Trần Não, Quận 2, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserVy1997@', N'Lê Thảo Vy', '1997-11-28', N'Nữ', '0315000060', 'lethaovy1997@gmail.com', N'Số 30, Đường Phan Xích Long, Phú Nhuận, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserPhuoc1979@', N'Đinh Văn Phước', '1979-04-10', N'Nam', '0915000061', 'dinhvanphuoc1979@gmail.com', N'Số 45, Đường Lý Tự Trọng, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserPhuong1984@', N'Nguyễn Thị Phương', '1984-06-15', N'Nữ', '0315000062', 'nguyenthiphuong1984@gmail.com', N'Số 5, Đường Chùa Bộc, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserQuan1993@', N'Vũ Minh Quân', '1993-09-02', N'Nam', '0915000063', 'vuminhquan1993@gmail.com', N'Số 12, Đường Hoàng Diệu, Ba Đình, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserHuong1982@', N'Lê Thu Hương', '1982-12-20', N'Nữ', '0315000064', 'lethuhuong1982@gmail.com', N'Số 7, Đường Cao Thắng, Quận 3, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserDat1990@', N'Nguyễn Thành Đạt', '1990-01-25', N'Nam', '0915000065', 'nguyenthanhdat1990@gmail.com', N'Số 8, Đường Lê Hồng Phong, Ngô Quyền, Hải Phòng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserChau1995@', N'Trần Thị Châu', '1995-03-05', N'Nữ', '0315000066', 'tranthichau1995@gmail.com', N'Số 16, Đường Nguyễn Văn Trỗi, Phú Nhuận, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserBao1987@', N'Võ Quốc Bảo', '1987-07-14', N'Nam', '0915000067', 'voquocbao1987@gmail.com', N'Số 22, Đường Pasteur, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserAnh1989@', N'Đỗ Phương Anh', '1989-10-18', N'Nữ', '0315000068', 'dophuonganh1989@gmail.com', N'Số 31, Đường Thái Hà, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserDuy1996@', N'Hoàng Khắc Duy', '1996-11-23', N'Nam', '0915000069', 'hoangkhacduy1996@gmail.com', N'Số 10, Đường 2/9, Hải Châu, Đà Nẵng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserHa1983@', N'Phạm Thu Hà', '1983-04-19', N'Nữ', '0315000070', 'phamthuha1983@gmail.com', N'Số 5, Đường Trần Nguyên Hãn, Lê Chân, Hải Phòng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserKhang1991@', N'Nguyễn Duy Khang', '1991-08-01', N'Nam', '0915000071', 'nguyenduykhang1991@gmail.com', N'Số 14, Đường Hoàng Hoa Thám, Tân Bình, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserLan1986@', N'Hoàng Ngọc Lan', '1986-02-12', N'Nữ', '0315000072', 'hoangngoclan1986@gmail.com', N'Số 19, Đường Phố Huế, Hai Bà Trưng, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserNam1978@', N'Lê Văn Nam', '1978-05-20', N'Nam', '0915000073', 'levannam1978@gmail.com', N'Số 2, Đường Hàm Nghi, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserMai1997@', N'Vũ Thị Mai', '1997-09-25', N'Nữ', '0315000074', 'vuthimai1997@gmail.com', N'Số 4, Ngõ 120, Hoàng Quốc Việt, Cầu Giấy, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserNghia1985@', N'Trần Trọng Nghĩa', '1985-12-08', N'Nam', '0915000075', 'trantrongnghia1985@gmail.com', N'Số 25, Đường Cống Quỳnh, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserThao1990@', N'Lê Hồng Thảo', '1990-03-14', N'Nữ', '0315000076', 'lehongthao1990@gmail.com', N'Số 3, Đường Nguyễn Oanh, Gò Vấp, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserThinh1982@', N'Đinh Quang Thịnh', '1982-10-02', N'Nam', '0915000077', 'dinhquangthinh1982@gmail.com', N'Số 11, Đường Tô Hiến Thành, Hai Bà Trưng, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTram1987@', N'Đặng Thanh Trâm', '1987-06-28', N'Nữ', '0315000078', 'dangthanhtram1987@gmail.com', N'Số 17, Đường Lê Văn Lương, Thanh Xuân, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserTuan1994@', N'Nguyễn Anh Tuấn', '1994-11-07', N'Nam', '0915000079', 'nguyenanhtuan1994@gmail.com', N'Số 50, Đường Hùng Vương, Ninh Kiều, Cần Thơ', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserVan1981@', N'Nguyễn Thị Vân', '1981-01-31', N'Nữ', '0315000080', 'nguyenthivan1981@gmail.com', N'Số 23, Đường Láng, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserViet1976@', N'Phạm Quang Việt', '1976-08-20', N'Nam', '0915000081', 'phamquangviet1976@gmail.com', N'Số 4, Đường Nguyễn Bỉnh Khiêm, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserXuan1988@', N'Hồ Thị Xuân', '1988-03-03', N'Nữ', '0315000082', 'hothixuan1988@gmail.com', N'Số 12, Đường Lý Thái Tổ, Hoàn Kiếm, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserYen2001@', N'Phan Hoàng Yến', '2001-07-12', N'Nữ', '0915000083', 'phanhoangyen2001@gmail.com', N'Số 5, Đường Trần Phú, Hà Đông, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserAnh1984@', N'Ngô Tuấn Anh', '1984-09-05', N'Nam', '0315000084', 'ngotuananh1984@gmail.com', N'Số 101, Đường Võ Thị Sáu, Quận 3, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserBao1991@', N'Lê Quốc Bảo', '1991-01-19', N'Nam', '0915000085', 'lequocbao1991@gmail.com', N'Số 20, Đường Điện Biên Phủ, Bình Thạnh, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserChau1987@', N'Nguyễn Ngọc Châu', '1987-04-26', N'Nữ', '0315000086', 'nguyenngocchau1987@gmail.com', N'Số 30, Đường Phan Bội Châu, Hồng Bàng, Hải Phòng', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserDat1998@', N'Trần Tiến Đạt', '1998-08-07', N'Nam', '0915000087', 'trantiendat1998@gmail.com', N'Số 44, Đường Lê Thánh Tôn, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserGiang1981@', N'Vũ Thu Giang', '1981-11-16', N'Nữ', '0315000088', 'vuthugiang1981@gmail.com', N'Số 5, Ngõ 10, Lạc Long Quân, Tây Hồ, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'Hieu1975@', N'Phạm Trung Hiếu', '1975-02-23', N'Nam', '0915000089', 'phamtrunghieu1975@gmail.com', N'Số 11, Đường Trần Quang Khải, Quận 1, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserKhanh1993@', N'Đinh Thị Khánh', '1993-05-01', N'Nữ', '0315000090', 'dinhthikhanh1993@gmail.com', N'Số 18, Đường Nguyễn Chí Thanh, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserLong1989@', N'Trần Hùng Long', '1989-08-10', N'Nam', '0915000091', 'tranhunglong1989@gmail.com', N'Số 7, Đường Tôn Đức Thắng, Đống Đa, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserMy1999@', N'Lê Thị Trà My', '1999-01-15', N'Nữ', '0315000092', 'lethitramy1999@gmail.com', N'Số 92, Đường Nguyễn Hữu Cảnh, Bình Thạnh, TP. HCM', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserNam1980@', N'Nguyễn Hoài Nam', '1980-03-05', N'Nam', '0915000093', 'nguyenhoainam1980@gmail.com', N'Số 15, Đường Cầu Giấy, Cầu Giấy, Hà Nội', N'Hoạt động', N'Patient';
EXEC InsertUser 'UserOanh1992@', N'Phạm Thị Oanh', '1992-06-20', N'Nữ', '0315000094', 'phamthioanh1992@gmail.com', N'Số 28, Đường Bạch Đằng, Hải Châu, Đà Nẵng', N'Hoạt động', N'Patient';
GO

--- Procedure Thêm Giấy tờ Tùy thân (identity_document)
CREATE PROCEDURE InsertIdentityDocument
    @UserID INT,
    @IdType NVARCHAR(20),
    @IdNumber VARCHAR(50),
    @ExpireDate DATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra các giá trị không được để trống
    IF (@IdType IS NULL OR LTRIM(RTRIM(@IdType)) = ''
        OR @IdNumber IS NULL OR LTRIM(RTRIM(@IdNumber)) = ''
        OR @ExpireDate IS NULL)
    BEGIN
        THROW 50001, N'Loại giấy tờ, Số giấy tờ và Ngày hết hạn không được để trống.', 1;
    END;

    -- Kiểm tra user tồn tại
    IF NOT EXISTS (SELECT 1 FROM user_account WHERE user_id = @UserID)
    BEGIN
        THROW 50002, N'UserID không tồn tại trong user_account.', 1;
    END;

    -- Kiểm tra user đã có giấy tờ tùy thân chưa (chỉ được 1 giấy tờ)
    IF EXISTS (
        SELECT 1
        FROM user_account
        WHERE user_id = @UserID
        AND id_number IS NOT NULL
    )
    BEGIN
        THROW 50003, N'User này đã có giấy tờ tùy thân.', 1;
    END;

    -- Kiểm tra số giấy tờ không được trùng với user khác
    IF EXISTS (
        SELECT 1
        FROM user_account
        WHERE id_number = @IdNumber
    )
    BEGIN
        THROW 50004, N'Số giấy tờ này đã tồn tại.', 1;
    END;

    -- Cập nhật giấy tờ cho user
    UPDATE user_account
    SET 
        id_type = @IdType,
        id_number = @IdNumber,
        id_expiration_date = @ExpireDate
    WHERE user_id = @UserID;
END;
GO


--- 50 Bác sĩ (ID 1-50)
EXEC InsertIdentityDocument 1, N'CCCD', '001075123456', '2032-05-10';
EXEC InsertIdentityDocument 2, N'CCCD', '048180234567', '2040-11-20';
EXEC InsertIdentityDocument 3, N'CCCD', '035082345678', '2035-01-30';
EXEC InsertIdentityDocument 4, N'CCCD', '001185456789', '2050-07-15';
EXEC InsertIdentityDocument 5, N'CCCD', '001076567890', '2031-03-12';
EXEC InsertIdentityDocument 6, N'CCCD', '048181678901', '2042-09-01';
EXEC InsertIdentityDocument 7, N'CCCD', '035083789012', '2038-02-18';
EXEC InsertIdentityDocument 8, N'CCCD', '001186890123', '2055-11-25';
EXEC InsertIdentityDocument 9, N'CCCD', '001077901234', '2033-06-05';
EXEC InsertIdentityDocument 10, N'CCCD', '048182012345', '2045-12-11';
EXEC InsertIdentityDocument 11, N'CCCD', '035084123456', '2030-04-22';
EXEC InsertIdentityDocument 12, N'CCCD', '001187234567', '2048-08-30';
EXEC InsertIdentityDocument 13, N'CCCD', '001078345678', '2032-08-14';
EXEC InsertIdentityDocument 14, N'CCCD', '048183026296', '2041-10-02';
EXEC InsertIdentityDocument 15, N'CCCD', '035085567890', '2052-05-19';
EXEC InsertIdentityDocument 16, N'CCCD', '001188678901', '2037-12-07';
EXEC InsertIdentityDocument 17, N'CCCD', '001079789012', '2034-11-23';
EXEC InsertIdentityDocument 18, N'CCCD', '048184890123', '2044-07-08';
EXEC InsertIdentityDocument 19, N'CCCD', '035086901234', '2058-09-15';
EXEC InsertIdentityDocument 20, N'CCCD', '001189012345', '2036-02-03';
EXEC InsertIdentityDocument 21, N'CCCD', '001080112233', '2040-04-10';
EXEC InsertIdentityDocument 22, N'CCCD', '048185223344', '2049-08-16';
EXEC InsertIdentityDocument 23, N'CCCD', '035087334455', '2031-10-28';
EXEC InsertIdentityDocument 24, N'CCCD', '001081449996', '2051-07-17';
EXEC InsertIdentityDocument 25, N'CCCD', '048186556677', '2039-05-21';
EXEC InsertIdentityDocument 26, N'CCCD', '035088667788', '2043-11-09';
EXEC InsertIdentityDocument 27, N'CCCD', '001182778899', '2034-09-02';
EXEC InsertIdentityDocument 28, N'CCCD', '048087889900', '2053-03-27';
EXEC InsertIdentityDocument 29, N'CCCD', '035189990011', '2038-06-14';
EXEC InsertIdentityDocument 30, N'CCCD', '001083001122', '2047-11-03';
EXEC InsertIdentityDocument 31, N'CCCD', '048188112233', '2032-01-08';
EXEC InsertIdentityDocument 32, N'CCCD', '035090223344', '2056-04-17';
EXEC InsertIdentityDocument 33, N'CCCD', '001084334455', '2036-02-13';
EXEC InsertIdentityDocument 34, N'CCCD', '048189445566', '2041-05-30';
EXEC InsertIdentityDocument 35, N'CCCD', '035091556677', '2050-07-22';
EXEC InsertIdentityDocument 36, N'CCCD', '001085667788', '2033-06-09';
EXEC InsertIdentityDocument 37, N'CCCD', '048190778899', '2046-09-07';
EXEC InsertIdentityDocument 38, N'CCCD', '035092889900', '2059-01-24';
EXEC InsertIdentityDocument 39, N'CCCD', '001086990011', '2031-10-18';
EXEC InsertIdentityDocument 40, N'CCCD', '048191001122', '2044-02-05';
EXEC InsertIdentityDocument 41, N'CCCD', '035093112233', '2054-05-13';
EXEC InsertIdentityDocument 42, N'CCCD', '001087223344', '2039-12-29';
EXEC InsertIdentityDocument 43, N'CCCD', '048192334455', '2049-03-08';
EXEC InsertIdentityDocument 44, N'CCCD', '035094445566', '2057-06-20';
EXEC InsertIdentityDocument 45, N'CCCD', '001088556677', '2034-08-01';
EXEC InsertIdentityDocument 46, N'CCCD', '048193667788', '2048-09-10';
EXEC InsertIdentityDocument 47, N'CCCD', '035095778899', '2053-10-31';
EXEC InsertIdentityDocument 48, N'CCCD', '001089889900', '2037-10-04';
EXEC InsertIdentityDocument 49, N'CCCD', '048194990011', '2046-11-16';
EXEC InsertIdentityDocument 50, N'CCCD', '035096001122', '2052-01-01';

--- 15 KTV (ID 51-65)
EXEC InsertIdentityDocument 51, N'CCCD', '092090123123', '2038-01-01';
EXEC InsertIdentityDocument 52, N'CCCD', '092192234234', '2040-02-02';
EXEC InsertIdentityDocument 53, N'CCCD', '092095345345', '2051-03-03';
EXEC InsertIdentityDocument 54, N'CCCD', '092193456456', '2039-04-04';
EXEC InsertIdentityDocument 55, N'CCCD', '092091567567', '2043-05-05';
EXEC InsertIdentityDocument 56, N'CCCD', '092194678678', '2055-06-06';
EXEC InsertIdentityDocument 57, N'CCCD', '092096789789', '2034-07-07';
EXEC InsertIdentityDocument 58, N'CCCD', '092190890890', '2047-08-08';
EXEC InsertIdentityDocument 59, N'CCCD', '092093901901', '2050-09-09';
EXEC InsertIdentityDocument 60, N'CCCD', '092195012012', '2036-10-10';
EXEC InsertIdentityDocument 61, N'CCCD', '092092123123', '2042-11-11';
EXEC InsertIdentityDocument 62, N'CCCD', '092194234234', '2053-12-12';
EXEC InsertIdentityDocument 63, N'CCCD', '092090345345', '2030-01-13';
EXEC InsertIdentityDocument 64, N'CCCD', '092196456456', '2044-02-14';
EXEC InsertIdentityDocument 65, N'CCCD', '092091567568', '2057-03-15';

--- 7 Thu ngân (ID 66-72)
EXEC InsertIdentityDocument 66, N'CCCD', '033195111222', '2033-03-10';
EXEC InsertIdentityDocument 67, N'CCCD', '033092222333', '2046-07-15';
EXEC InsertIdentityDocument 68, N'CCCD', '033198333444', '2051-11-20';
EXEC InsertIdentityDocument 69, N'CCCD', '033090444555', '2030-05-01';
EXEC InsertIdentityDocument 70, N'CCCD', '033197555666', '2040-09-08';
EXEC InsertIdentityDocument 71, N'CCCD', '033088666777', '2058-12-14';
EXEC InsertIdentityDocument 72, N'CCCD', '033194777888', '2037-06-22';

--- 5 Tiếp tân (ID 73-77)
EXEC InsertIdentityDocument 73, N'CCCD', '034196111333', '2039-02-18';
EXEC InsertIdentityDocument 74, N'CCCD', '034093222444', '2045-08-25';
EXEC InsertIdentityDocument 75, N'CCCD', '034199333555', '2054-10-05';
EXEC InsertIdentityDocument 76, N'CCCD', '034095444666', '2035-04-30';
EXEC InsertIdentityDocument 77, N'CCCD', '034197555777', '2048-01-12';
EXEC InsertIdentityDocument 78, N'CCCD', '035080111444', '2036-06-19';
EXEC InsertIdentityDocument 79, N'CCCD', '035085222555', '2043-11-09';
EXEC InsertIdentityDocument 80, N'CCCD', '035090333666', '2059-07-28';
--- 97 bệnh nhân
EXEC InsertIdentityDocument 81, N'CCCD', '001090123456', '2030-03-15';
EXEC InsertIdentityDocument 82, N'CCCD', '002185234567', '2040-07-20';
EXEC InsertIdentityDocument 83, N'CCCD', '003078345678', '2035-11-02';
EXEC InsertIdentityDocument 84, N'CCCD', '004195456789', '2045-01-10';
EXEC InsertIdentityDocument 85, N'CCCD', '005082567890', '2032-09-05';
EXEC InsertIdentityDocument 86, N'CCCD', '006198678901', '2050-04-12';
EXEC InsertIdentityDocument 87, N'CCCD', '007092789012', '2042-06-25';
EXEC InsertIdentityDocument 88, N'CCCD', '008188890123', '2038-12-30';
EXEC InsertIdentityDocument 89, N'CCCD', '009070901234', '2031-02-18';
EXEC InsertIdentityDocument 90, N'CCCD', '010197012345', '2053-10-08';
EXEC InsertIdentityDocument 91, N'CCCD', '011083123456', '2037-05-29';
EXEC InsertIdentityDocument 92, N'CCCD', '012193234567', '2044-08-14';
EXEC InsertIdentityDocument 93, N'CCCD', '014089345678', '2039-04-03';
EXEC InsertIdentityDocument 94, N'CCCD', '015191456789', '2052-07-22';
EXEC InsertIdentityDocument 95, N'CCCD', '016086567890', '2036-10-17';
EXEC InsertIdentityDocument 96, N'CCCD', '017199678901', '2058-03-01';
EXEC InsertIdentityDocument 97, N'CCCD', '018075789012', '2030-06-19';
EXEC InsertIdentityDocument 98, N'CCCD', '019181890123', '2041-08-08';
EXEC InsertIdentityDocument 99, N'CCCD', '020300901234', '2059-12-12';
EXEC InsertIdentityDocument 100, N'CCCD', '022087012345', '2034-02-28';
EXEC InsertIdentityDocument 101, N'CCCD', '024094123456', '2048-05-14';
EXEC InsertIdentityDocument 102, N'CCCD', '025184234567', '2033-09-21';
EXEC InsertIdentityDocument 103, N'CCCD', '026096345678', '2056-01-07';
EXEC InsertIdentityDocument 104, N'CCCD', '027180456789', '2037-04-16';
EXEC InsertIdentityDocument 105, N'CCCD', '028077567890', '2032-11-23';
EXEC InsertIdentityDocument 106, N'CCCD', '029190678901', '2054-08-01';
EXEC InsertIdentityDocument 107, N'CCCD', '030086789012', '2036-03-10';
EXEC InsertIdentityDocument 108, N'CCCD', '031198890123', '2051-10-15';
EXEC InsertIdentityDocument 109, N'CCCD', '032083901234', '2035-12-05';
EXEC InsertIdentityDocument 110, N'CCCD', '034195012345', '2049-02-20';
EXEC InsertIdentityDocument 111, N'CCCD', '035076123456', '2030-06-06';
EXEC InsertIdentityDocument 112, N'CCCD', '036187234567', '2041-09-11';
EXEC InsertIdentityDocument 113, N'CCCD', '037094345678', '2052-01-01';
EXEC InsertIdentityDocument 114, N'CCCD', '038189456789', '2038-05-18';
EXEC InsertIdentityDocument 115, N'CCCD', '040081567890', '2034-07-30';
EXEC InsertIdentityDocument 116, N'CCCD', '042196678901', '2055-10-25';
EXEC InsertIdentityDocument 117, N'CCCD', '044080789012', '2032-02-14';
EXEC InsertIdentityDocument 118, N'CCCD', '045185890123', '2046-06-20';
EXEC InsertIdentityDocument 119, N'CCCD', '046092901234', '2049-09-09';
EXEC InsertIdentityDocument 120, N'CCCD', '048197012345', '2053-12-15';
EXEC InsertIdentityDocument 121, N'CCCD', '049088123456', '2037-01-28';
EXEC InsertIdentityDocument 122, N'CCCD', '051191234567', '2043-03-12';
EXEC InsertIdentityDocument 123, N'CCCD', '052099345678', '2058-07-07';
EXEC InsertIdentityDocument 124, N'CCCD', '054182456789', '2031-10-20';
EXEC InsertIdentityDocument 125, N'CCCD', '056079567890', '2035-11-11';
EXEC InsertIdentityDocument 126, N'CCCD', '058184678901', '2040-04-05';
EXEC InsertIdentityDocument 127, N'CCCD', '060093789012', '2050-08-19';
EXEC InsertIdentityDocument 128, N'CCCD', '062198890123', '2057-12-24';
EXEC InsertIdentityDocument 129, N'CCCD', '064087901234', '2034-01-30';
EXEC InsertIdentityDocument 130, N'CCCD', '066192012345', '2044-06-02';
EXEC InsertIdentityDocument 131, N'CCCD', '067081123456', '2036-05-15';
EXEC InsertIdentityDocument 132, N'CCCD', '068186234567', '2047-09-01';
EXEC InsertIdentityDocument 133, N'CCCD', '070090345678', '2050-11-10';
EXEC InsertIdentityDocument 134, N'CCCD', '072183456789', '2032-02-25';
EXEC InsertIdentityDocument 135, N'CCCD', '074077567890', '2035-07-12';
EXEC InsertIdentityDocument 136, N'CCCD', '075194678901', '2054-10-05';
EXEC InsertIdentityDocument 137, N'CCCD', '077085789012', '2039-01-20';
EXEC InsertIdentityDocument 138, N'CCCD', '079191890123', '2041-03-30';
EXEC InsertIdentityDocument 139, N'CCCD', '080088901234', '2049-08-18';
EXEC InsertIdentityDocument 140, N'CCCD', '082197012345', '2056-11-28';
EXEC InsertIdentityDocument 141, N'CCCD', '083079123456', '2031-04-10';
EXEC InsertIdentityDocument 142, N'CCCD', '084184234567', '2042-06-15';
EXEC InsertIdentityDocument 143, N'CCCD', '086093345678', '2050-09-02';
EXEC InsertIdentityDocument 144, N'CCCD', '087182456789', '2037-12-20';
EXEC InsertIdentityDocument 145, N'CCCD', '089090567890', '2048-01-25';
EXEC InsertIdentityDocument 146, N'CCCD', '091195678901', '2053-03-05';
EXEC InsertIdentityDocument 147, N'CCCD', '092087789012', '2033-07-14';
EXEC InsertIdentityDocument 148, N'CCCD', '093189890123', '2045-10-18';
EXEC InsertIdentityDocument 149, N'CCCD', '094096901234', '2059-11-23';
EXEC InsertIdentityDocument 150, N'CCCD', '095183012345', '2038-04-19';
EXEC InsertIdentityDocument 151, N'CCCD', '001091123456', '2041-08-01';
EXEC InsertIdentityDocument 152, N'CCCD', '002186234567', '2036-02-12';
EXEC InsertIdentityDocument 153, N'CCCD', '003078345668', '2032-05-20';
EXEC InsertIdentityDocument 154, N'CCCD', '004197456789', '2052-09-25';
EXEC InsertIdentityDocument 155, N'CCCD', '005085567890', '2039-12-08';
EXEC InsertIdentityDocument 156, N'CCCD', '006190678901', '2047-03-14';
EXEC InsertIdentityDocument 157, N'CCCD', '007082789012', '2034-10-02';
EXEC InsertIdentityDocument 158, N'CCCD', '008187890123', '2040-06-28';
EXEC InsertIdentityDocument 159, N'CCCD', '009094901234', '2051-11-07';
EXEC InsertIdentityDocument 160, N'CCCD', '010181012345', '2035-01-31';
EXEC InsertIdentityDocument 161, N'CCCD', '011076123456', '2030-08-20';
EXEC InsertIdentityDocument 162, N'CCCD', '012188234567', '2043-03-03';
EXEC InsertIdentityDocument 163, N'CCCD', '014301345678', '2059-07-12';
EXEC InsertIdentityDocument 164, N'CCCD', '015084456789', '2038-09-05';
EXEC InsertIdentityDocument 165, N'CCCD', '016091567890', '2046-01-19';
EXEC InsertIdentityDocument 166, N'CCCD', '017187678901', '2040-04-26';
EXEC InsertIdentityDocument 167, N'CCCD', '018098789012', '2055-08-07';
EXEC InsertIdentityDocument 168, N'CCCD', '019181890113', '2033-11-16';
EXEC InsertIdentityDocument 169, N'CCCD', '020075901234', '2031-02-23';
EXEC InsertIdentityDocument 170, N'CCCD', '022193012345', '2047-05-01';
EXEC InsertIdentityDocument 171, N'CCCD', '024089123456', '2039-08-10';
EXEC InsertIdentityDocument 172, N'CCCD', '025199234567', '2058-01-15';
EXEC InsertIdentityDocument 173, N'CCCD', '026080345678', '2034-03-05';
EXEC InsertIdentityDocument 174, N'CCCD', '027192456789', '2045-06-20';
GO

--- Procedure Thêm Bệnh nhân (patient)
CREATE PROCEDURE InsertPatient
    @UserID INT,
    @BhytNo VARCHAR(50)
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM user_account WHERE user_id = @UserID)
    BEGIN
        RAISERROR(N'UserID này không tồn tại trong bảng user_account.', 16, 1);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM patient WHERE user_id = @UserID)
    BEGIN
        RAISERROR(N'Bệnh nhân với UserID này đã tồn tại.', 16, 1);
        RETURN;
    END
    IF @BhytNo IS NOT NULL AND @BhytNo != ''
    BEGIN
        IF EXISTS (SELECT 1 FROM patient WHERE bhyt_no = @BhytNo)
        BEGIN
            RAISERROR(N'Số BHYT này đã được sử dụng.', 16, 1);
            RETURN;
        END
    END
    ELSE
    BEGIN
        SET @BhytNo = NULL; 
    END
    INSERT INTO patient (user_id, bhyt_no)
    VALUES (@UserID, @BhytNo);
END
GO

EXEC InsertPatient 81, 'HN2010000000081';
EXEC InsertPatient 82, 'HN2010000000082';
EXEC InsertPatient 83, 'HN2010000000083';
EXEC InsertPatient 84, 'HN2010000000084';
EXEC InsertPatient 85, 'HN2010000000085';
EXEC InsertPatient 86, 'HN2010000000086';
EXEC InsertPatient 87, 'HN2010000000087';
EXEC InsertPatient 88, 'HN2010000000088';
EXEC InsertPatient 89, 'HN2010000000089';
EXEC InsertPatient 90, 'HN2010000000090';
EXEC InsertPatient 91, 'HN2010000000091';
EXEC InsertPatient 92, 'HN2010000000092';
EXEC InsertPatient 93, 'HN2010000000093';
EXEC InsertPatient 94, 'HN2010000000094';
EXEC InsertPatient 95, 'HN2010000000095';
EXEC InsertPatient 96, 'HN2010000000096';
EXEC InsertPatient 97, 'HN2010000000097';
EXEC InsertPatient 98, 'HN2010000000098';
EXEC InsertPatient 99, 'HN2010000000099';
EXEC InsertPatient 100, 'HN2010000000100';
EXEC InsertPatient 101, 'HN2010000000101';
EXEC InsertPatient 102, 'HN2010000000102';
EXEC InsertPatient 103, 'HN2010000000103';
EXEC InsertPatient 104, 'HN2010000000104';
EXEC InsertPatient 105, 'HN2010000000105';
EXEC InsertPatient 106, 'HN2010000000106';
EXEC InsertPatient 107, 'HN2010000000107';
EXEC InsertPatient 108, 'HN2010000000108';
EXEC InsertPatient 109, 'HN2010000000109';
EXEC InsertPatient 110, 'HN2010000000110';
EXEC InsertPatient 111, 'HN2010000000111';
EXEC InsertPatient 112, 'HN2010000000112';
EXEC InsertPatient 113, 'HN2010000000113';
EXEC InsertPatient 114, 'HN2010000000114';
EXEC InsertPatient 115, 'HN2010000000115';
EXEC InsertPatient 116, 'HN2010000000116';
EXEC InsertPatient 117, 'HN2010000000117';
EXEC InsertPatient 118, 'HN2010000000118';
EXEC InsertPatient 119, 'HN2010000000119';
EXEC InsertPatient 120, 'HN2010000000120';
EXEC InsertPatient 121, 'HN2010000000121';
EXEC InsertPatient 122, 'HN2010000000122';
EXEC InsertPatient 123, 'HN2010000000123';
EXEC InsertPatient 124, 'HN2010000000124';
EXEC InsertPatient 125, 'HN2010000000125';
EXEC InsertPatient 126, 'HN2010000000126';
EXEC InsertPatient 127, 'HN2010000000127';
EXEC InsertPatient 128, 'HN2010000000128';
EXEC InsertPatient 129, 'HN2010000000129';
EXEC InsertPatient 130, 'HN2010000000130';
EXEC InsertPatient 131, 'HN2010000000131';
EXEC InsertPatient 132, 'HN2010000000132';
EXEC InsertPatient 133, 'HN2010000000133';
EXEC InsertPatient 134, 'HN2010000000134';
EXEC InsertPatient 135, 'HN2010000000135';
EXEC InsertPatient 136, 'HN2010000000136';
EXEC InsertPatient 137, 'HN2010000000137';
EXEC InsertPatient 138, 'HN2010000000138';
EXEC InsertPatient 139, 'HN2010000000139';
EXEC InsertPatient 140, 'HN2010000000140';
EXEC InsertPatient 141, 'HN2010000000141';
EXEC InsertPatient 142, 'HN2010000000142';
EXEC InsertPatient 143, 'HN2010000000143';
EXEC InsertPatient 144, 'HN2010000000144';
EXEC InsertPatient 145, 'HN2010000000145';
EXEC InsertPatient 146, 'HN2010000000146';
EXEC InsertPatient 147, 'HN2010000000147';
EXEC InsertPatient 148, 'HN2010000000148';
EXEC InsertPatient 149, 'HN2010000000149';
EXEC InsertPatient 150, 'HN2010000000150';
EXEC InsertPatient 151, 'HN2010000000151';
EXEC InsertPatient 152, 'HN2010000000152';
EXEC InsertPatient 153, 'HN2010000000153';
EXEC InsertPatient 154, 'HN2010000000154';
EXEC InsertPatient 155, 'HN2010000000155';
EXEC InsertPatient 156, 'HN2010000000156';
EXEC InsertPatient 157, 'HN2010000000157';
EXEC InsertPatient 158, 'HN2010000000158';
EXEC InsertPatient 159, 'HN2010000000159';
EXEC InsertPatient 160, 'HN2010000000160';
EXEC InsertPatient 161, 'HN2010000000161';
EXEC InsertPatient 162, 'HN2010000000162';
EXEC InsertPatient 163, 'HN2010000000163';
EXEC InsertPatient 164, 'HN2010000000164';
EXEC InsertPatient 165, 'HN2010000000165';
EXEC InsertPatient 166, 'HN2010000000166';
EXEC InsertPatient 167, 'HN2010000000167';
EXEC InsertPatient 168, 'HN2010000000168';
EXEC InsertPatient 169, 'HN2010000000169';
EXEC InsertPatient 170, 'HN2010000000170';
EXEC InsertPatient 171, 'HN2010000000171';
EXEC InsertPatient 172, 'HN2010000000172';
EXEC InsertPatient 173, 'HN2010000000173';
EXEC InsertPatient 174, 'HN2010000000174';
GO

--PROCEDURE: thêm bác sĩ
CREATE PROCEDURE InsertDoctor
    @UserID INT,
    @HireDate DATE,
    @DepartmentID INT,
    @SpecialtyID INT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM user_account WHERE user_id = @UserID)
    BEGIN
        RAISERROR(N'UserID %d không tồn tại trong bảng user_account.', 16, 1, @UserID);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM doctor WHERE user_id = @UserID)
    BEGIN
        RAISERROR(N'Bác sĩ với UserID %d đã tồn tại.', 16, 1, @UserID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM department WHERE department_id = @DepartmentID)
    BEGIN
        RAISERROR(N'DepartmentID %d không tồn tại trong bảng department.', 16, 1, @DepartmentID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM specialty WHERE specialty_id = @SpecialtyID)
    BEGIN
        RAISERROR(N'SpecialtyID %d không tồn tại trong bảng specialty.', 16, 1, @SpecialtyID);
        RETURN;
    END
    INSERT INTO doctor (user_id, hire_date, department_id, specialty_id)
    VALUES (@UserID, @HireDate, @DepartmentID, @SpecialtyID);
END
GO

--- Khoa 1 (Nội tổng quát) -> Specialty 1 (Nội khoa TQ)
EXEC InsertDoctor 1, '2010-05-15', 1, 1;
EXEC InsertDoctor 2, '2012-10-01', 1, 1;
EXEC InsertDoctor 3, '2014-03-10', 1, 1;
EXEC InsertDoctor 4, '2016-08-20', 1, 1;

--- Khoa 2 (Ngoại tổng hợp) -> Specialty 2 (Ngoại khoa TQ)
EXEC InsertDoctor 5, '2011-06-20', 2, 2;
EXEC InsertDoctor 6, '2013-11-15', 2, 2;
EXEC InsertDoctor 7, '2015-02-25', 2, 2;
EXEC InsertDoctor 8, '2017-09-05', 2, 2;

--- Khoa 3 (Nhi) -> Specialty 3 (Nhi khoa)
EXEC InsertDoctor 9, '2010-08-01', 3, 3;
EXEC InsertDoctor 10, '2014-01-10', 3, 3;
EXEC InsertDoctor 11, '2016-04-14', 3, 3;
EXEC InsertDoctor 12, '2018-07-22', 3, 3;

--- Khoa 4 (Sản - Phụ khoa) -> Specialty 4 (Sản Phụ khoa)
EXEC InsertDoctor 13, '2011-09-10', 4, 4;
EXEC InsertDoctor 14, '2015-03-05', 4, 4;
EXEC InsertDoctor 15, '2017-06-18', 4, 4;
EXEC InsertDoctor 16, '2019-11-28', 4, 4;

--- Khoa 5 (Tai - Mũi - Họng) -> Specialty 5 (Tai Mũi Họng)
EXEC InsertDoctor 17, '2012-02-20', 5, 5;
EXEC InsertDoctor 18, '2016-07-10', 5, 5;
EXEC InsertDoctor 19, '2018-10-01', 5, 5;
EXEC InsertDoctor 20, '2020-01-15', 5, 5;

--- Khoa 6 (Mắt) -> Specialty 6 (Nhãn khoa)
EXEC InsertDoctor 21, '2013-05-12', 6, 6;
EXEC InsertDoctor 22, '2017-08-16', 6, 6;
EXEC InsertDoctor 23, '2019-11-02', 6, 6;

--- Khoa 7 (Răng - Hàm - Mặt) -> Specialty 7 (Răng Hàm Mặt)
EXEC InsertDoctor 24, '2014-07-17', 7, 7;
EXEC InsertDoctor 25, '2018-05-21', 7, 7;
EXEC InsertDoctor 26, '2020-11-09', 7, 7;

--- Khoa 8 (Da liễu) -> Specialty 8 (Da Liễu)
EXEC InsertDoctor 27, '2015-09-02', 8, 8;
EXEC InsertDoctor 28, '2019-03-27', 8, 8;
EXEC InsertDoctor 29, '2021-06-14', 8, 8;

--- Khoa 9 (Tim mạch) -> Specialty 9 (Tim Mạch)
EXEC InsertDoctor 30, '2015-11-03', 9, 9;
EXEC InsertDoctor 31, '2020-01-08', 9, 9;
EXEC InsertDoctor 32, '2022-04-17', 9, 9;

--- Khoa 10 (Hô hấp) -> Specialty 10 (Hô Hấp)
EXEC InsertDoctor 33, '2016-02-13', 10, 10;
EXEC InsertDoctor 34, '2021-05-30', 10, 10;
EXEC InsertDoctor 35, '2023-07-22', 10, 10;

--- Khoa 11 (Cấp cứu) -> Specialty 11 (Cấp Cứu)
EXEC InsertDoctor 36, '2017-06-09', 11, 11;
EXEC InsertDoctor 37, '2022-09-07', 11, 11;
EXEC InsertDoctor 38, '2024-01-24', 11, 11;

--- Khoa 12 (Xét nghiệm) -> Specialty 1 (Nội khoa TQ)
EXEC InsertDoctor 39, '2018-10-18', 12, 1;
EXEC InsertDoctor 40, '2023-02-05', 12, 1;
EXEC InsertDoctor 41, '2024-05-13', 12, 1;

--- Khoa 13 (Chẩn đoán hình ảnh) -> Specialty 12 (Chẩn đoán Hình ảnh)
EXEC InsertDoctor 42, '2019-12-29', 13, 12;
EXEC InsertDoctor 43, '2024-03-08', 13, 12;
EXEC InsertDoctor 44, '2025-01-20', 13, 12;

--- Khoa 14 (Dược) -> Specialty 1 (Nội khoa TQ) (Vì Dược sĩ cao cấp)
EXEC InsertDoctor 45, '2020-08-01', 14, 1;
EXEC InsertDoctor 46, '2024-09-10', 14, 1;
EXEC InsertDoctor 47, '2025-05-31', 14, 1;

--- Khoa 15 (Dinh dưỡng) -> Specialty 1 (Nội khoa TQ) (Chuyên khoa nền tảng)
EXEC InsertDoctor 48, '2021-10-04', 15, 1;
EXEC InsertDoctor 49, '2024-11-16', 15, 1;
EXEC InsertDoctor 50, '2025-06-01', 15, 1;
GO

---------------------------------------------------------------------
-- 5. QUẢN LÝ QUY TRÌNH KHÁM CHỮA BỆNH
---------------------------------------------------------------------

--- Procedure Thêm Bệnh án (medical_record)
CREATE PROCEDURE InsertMedicalRecord
    @PatientID INT,
    @DoctorID INT,
    @StartDate DATETIME,
    @Diagnosis NVARCHAR(MAX),
    @Note NVARCHAR(MAX),
    @Status NVARCHAR(20) = N'Đang điều trị',
    @EndDate DATETIME = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM patient WHERE user_id = @PatientID)
    BEGIN
        RAISERROR(N'PatientID %d không tồn tại trong bảng patient.', 16, 1, @PatientID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM doctor WHERE user_id = @DoctorID)
    BEGIN
        RAISERROR(N'DoctorID %d không tồn tại trong bảng doctor.', 16, 1, @DoctorID);
        RETURN;
    END
    IF @EndDate IS NOT NULL AND @EndDate < @StartDate
    BEGIN
        RAISERROR(N'Ngày kết thúc không thể nhỏ hơn ngày bắt đầu.', 16, 1);
        RETURN;
    END
    IF @Status = N'Hoàn thành' AND @EndDate IS NULL
    BEGIN
        RAISERROR(N'Bệnh án "Hoàn thành" phải có EndDate.', 16, 1);
        RETURN;
    END
    
    IF @Status = N'Đang điều trị' AND @EndDate IS NOT NULL
    BEGIN
        RAISERROR(N'Bệnh án "Đang điều trị" không thể có EndDate.', 16, 1);
        RETURN;
    END
    INSERT INTO medical_record (patient_id, doctor_id, start_date, end_date, diagnosis, note, status)
    VALUES (@PatientID, @DoctorID, @StartDate, @EndDate, @Diagnosis, @Note, @Status);
END
GO

EXEC InsertMedicalRecord 81, 1, '2023-01-10', N'Viêm họng cấp', N'Nghỉ ngơi, uống nhiều nước ấm.', N'Hoàn thành', '2023-01-15';
EXEC InsertMedicalRecord 82, 5, '2022-11-05', N'Gãy xương cẳng tay trái', N'Bó bột 4 tuần, tái khám sau 1 tuần.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 83, 30, '2024-05-20', N'Rối loạn nhịp tim (Ngoại tâm thu)', N'Theo dõi Holter 24h. Hạn chế Caffein.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 84, 13, '2023-03-01', N'Viêm đường tiết niệu', N'Kê đơn kháng sinh 7 ngày. Uống nhiều nước.', N'Hoàn thành', '2023-03-08';
EXEC InsertMedicalRecord 85, 27, '2022-09-15', N'Viêm da cơ địa (Eczema)', N'Kê đơn kem bôi Corticoid và dưỡng ẩm.', N'Hoàn thành', '2022-09-22';
EXEC InsertMedicalRecord 86, 9, '2024-01-20', N'Sốt virus, ho có đờm', N'Nghỉ ngơi, hạ sốt bằng Paracetamol.', N'Hoàn thành', '2024-01-25';
EXEC InsertMedicalRecord 87, 24, '2023-11-10', N'Sâu răng hàm số 6', N'Chỉ định trám răng.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 88, 21, '2025-01-15', N'Cận thị (Tăng 0.5 độ)', N'Đo lại kính và thay kính mới. Nhỏ mắt dưỡng ẩm.', N'Hoàn thành', '2025-01-15';
EXEC InsertMedicalRecord 89, 36, '2024-08-05', N'Đau bụng cấp vùng thượng vị', N'Nghi ngờ loét dạ dày. Chỉ định nội soi.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 90, 4, '2023-07-30', N'Khám sức khỏe tổng quát', N'Kết quả bình thường, hẹn tái khám 6 tháng.', N'Hoàn thành', '2023-07-30';
EXEC InsertMedicalRecord 91, 31, '2022-04-10', N'Tăng huyết áp vô căn', N'Kê đơn Amlodipine 5mg. Tái khám 1 tháng.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 92, 14, '2024-09-01', N'Khám thai định kỳ (Tuần 12)', N'Siêu âm 4D, thai phát triển bình thường.', N'Hoàn thành', '2024-09-01';
EXEC InsertMedicalRecord 93, 33, '2023-10-10', N'Viêm phế quản co thắt', N'Kê đơn thuốc giãn phế quản dạng xịt (Salbutamol).', N'Hoàn thành', '2023-10-17';
EXEC InsertMedicalRecord 94, 28, '2022-08-20', N'Nấm da đầu (Tinea Capitis)', N'Kê đơn dầu gội Nizoral và thuốc uống.', N'Hoàn thành', '2022-09-10';
EXEC InsertMedicalRecord 95, 25, '2024-02-15', N'Nhổ răng khôn (Răng số 8 hàm dưới)', N'Thủ thuật thành công, hẹn cắt chỉ.', N'Hoàn thành', '2024-02-22';
EXEC InsertMedicalRecord 101, 7, '2023-05-18', N'Viêm nha chu', N'Vệ sinh răng miệng, cạo vôi răng.', N'Hoàn thành', '2023-05-25';
EXEC InsertMedicalRecord 102, 18, '2024-04-20', N'Viêm xoang dị ứng', N'Kê đơn thuốc xịt mũi và kháng histamin.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 103, 34, '2022-10-30', N'Hen phế quản (Tái khám)', N'Bệnh nhân ổn định, tiếp tục dùng thuốc dự phòng.', N'Hoàn thành', '2022-10-30';
EXEC InsertMedicalRecord 105, 42, '2025-01-10', N'Siêu âm ổ bụng tổng quát', N'Gan nhiễm mỡ độ 1. Tư vấn thay đổi chế độ ăn.', N'Hoàn thành', '2025-01-10';
EXEC InsertMedicalRecord 110, 48, '2024-06-15', N'Suy dinh dưỡng (Trẻ em)', N'Tư vấn chế độ ăn dặm, bổ sung Kẽm và Vitamin D3.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 115, 10, '2023-11-20', N'Viêm phổi cộng đồng (CAP)', N'Chỉ định nhập viện. Điều trị kháng sinh tĩnh mạch.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 120, 15, '2024-03-10', N'Theo dõi thai kỳ (Tuần 20)', N'Thai phát triển bình thường, kê đơn bổ sung Canxi.', N'Hoàn thành', '2024-03-10';
EXEC InsertMedicalRecord 125, 30, '2022-07-07', N'Hở van tim 2 lá (Nhẹ)', N'Không cần điều trị, tái khám định kỳ 6 tháng.', N'Hoàn thành', '2022-07-07';
EXEC InsertMedicalRecord 130, 27, '2025-02-01', N'Mụn trứng cá (Nặng)', N'Chỉ định Isotretinoin đường uống.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 135, 6, '2024-11-15', N'Đau đầu, mỏi vai gáy', N'Nghi ngờ thoái hóa đốt sống cổ. Chỉ định chụp X-quang.', N'Đang điều trị', NULL;
EXEC InsertMedicalRecord 140, 39, '2023-08-30', N'Kiểm tra sức khỏe (Xét nghiệm)', N'Chỉ số mỡ máu (Cholesterol) cao.', N'Hoàn thành', '2023-08-30';
EXEC InsertMedicalRecord 145, 11, '2022-01-20', N'Theo dõi sau nhiễm COVID-19', N'Bệnh nhân còn ho khan.', N'Hoàn thành', '2022-01-27';
EXEC InsertMedicalRecord 150, 49, '2024-12-01', N'Tư vấn dinh dưỡng (Tiểu đường)', N'Tư vấn chế độ ăn kiêng.', N'Hoàn thành', '2024-12-01';
EXEC InsertMedicalRecord 160, 3, '2023-09-09', N'Đái tháo đường Type 2 (Tái khám)', N'Đường huyết ổn định. Tiếp tục đơn Metformin.', N'Hoàn thành', '2023-09-09';
EXEC InsertMedicalRecord 170, 8, '2025-03-10', N'Chấn thương phần mềm (Ngã xe)', N'Vết thương đã được làm sạch, khâu 3 mũi.', N'Hoàn thành', '2025-03-17';
GO


--- Thêm cuộc hẹn
CREATE PROCEDURE InsertAppointment
    @PatientID INT,
    @DoctorID INT,
    @FacilityID INT,
    @AppointmentDate DATETIME,
    @Status NVARCHAR(20) = N'Đã xác nhận',
    @Note NVARCHAR(MAX) = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM patient WHERE user_id = @PatientID)
    BEGIN
        RAISERROR(N'PatientID %d không tồn tại.', 16, 1, @PatientID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM doctor WHERE user_id = @DoctorID)
    BEGIN
        RAISERROR(N'DoctorID %d không tồn tại.', 16, 1, @DoctorID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM facility WHERE facility_id = @FacilityID)
    BEGIN
        RAISERROR(N'FacilityID %d không tồn tại.', 16, 1, @FacilityID);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM appointment WHERE doctor_id = @DoctorID AND appointment_date = @AppointmentDate)
    BEGIN
        RAISERROR(N'Bác sĩ %d đã có lịch hẹn vào thời điểm này.', 16, 1, @DoctorID);
        RETURN;
    END
    INSERT INTO appointment (appointment_date, status, note, patient_id, doctor_id, facility_id)
    VALUES (@AppointmentDate, @Status, @Note, @PatientID, @DoctorID, @FacilityID);
END
GO

EXEC InsertAppointment 81, 1, 1, '2025-01-15 09:00:00', N'Đã xác nhận', N'Khám Nội tổng quát';
EXEC InsertAppointment 82, 5, 2, '2025-01-16 14:00:00', N'Đã xác nhận', N'Khám Ngoại';
EXEC InsertAppointment 83, 30, 1, '2025-01-17 10:30:00', N'Hoàn thành', N'Tái khám Tim mạch';
EXEC InsertAppointment 84, 13, 2, '2025-01-18 09:30:00', N'Hoàn thành', N'Khám thai';
EXEC InsertAppointment 85, 27, 1, '2025-01-20 15:00:00', N'Hoàn thành', N'Khám Da liễu';
EXEC InsertAppointment 86, 9, 2, '2025-01-21 10:00:00', N'Đã hủy', N'Khám Nhi (ho)';
EXEC InsertAppointment 87, 24, 1, '2025-01-22 16:00:00', N'Hoàn thành', N'Lấy cao răng';
EXEC InsertAppointment 88, 21, 2, '2025-01-23 11:00:00', N'Hoàn thành', N'Đo mắt';
EXEC InsertAppointment 89, 36, 1, '2025-01-24 08:30:00', N'Đã xác nhận', N'Khám Cấp cứu';
EXEC InsertAppointment 90, 4, 2, '2025-01-25 14:30:00', N'Hoàn thành', N'Khám sức khỏe tổng quát';
EXEC InsertAppointment 91, 31, 1, '2025-02-05 09:15:00', N'Hoàn thành', N'Tái khám Huyết áp';
EXEC InsertAppointment 92, 14, 2, '2025-02-06 10:15:00', N'Hoàn thành', N'Khám phụ khoa';
EXEC InsertAppointment 93, 33, 1, '2025-02-07 14:15:00', N'Hoàn thành', N'Khám Hô hấp';
EXEC InsertAppointment 94, 28, 2, '2025-02-08 15:15:00', N'Đã xác nhận', N'Nấm da';
EXEC InsertAppointment 95, 25, 1, '2025-02-10 16:15:00', N'Hoàn thành', N'Nhổ răng khôn';
EXEC InsertAppointment 96, 17, 2, '2025-02-11 08:45:00', N'Hoàn thành', N'Viêm Amidan';
EXEC InsertAppointment 97, 3, 1, '2025-02-12 09:45:00', N'Hoàn thành', N'Cảm cúm';
EXEC InsertAppointment 98, 6, 2, '2025-02-13 13:45:00', N'Hoàn thành', N'Khám trĩ';
EXEC InsertAppointment 99, 37, 1, '2025-02-14 14:45:00', N'Đã xác nhận', N'Đau bụng';
EXEC InsertAppointment 100, 22, 2, '2025-02-15 10:45:00', N'Hoàn thành', N'Viêm kết mạc';

--- Lô 2 (Hẹn 21-40)
EXEC InsertAppointment 101, 8, 1, '2025-03-01 08:00:00', N'Hoàn thành', N'Khám nha chu';
EXEC InsertAppointment 102, 18, 2, '2025-03-02 14:00:00', N'Đã xác nhận', N'Viêm xoang';
EXEC InsertAppointment 103, 34, 1, '2025-03-03 10:30:00', N'Hoàn thành', N'Tái khám Hen';
EXEC InsertAppointment 105, 42, 2, '2025-03-04 09:30:00', N'Hoàn thành', N'Siêu âm bụng';
EXEC InsertAppointment 110, 48, 1, '2025-03-05 15:00:00', N'Đã xác nhận', N'Tư vấn dinh dưỡng (con)';
EXEC InsertAppointment 115, 10, 2, '2025-03-06 10:00:00', N'Đã xác nhận', N'Viêm phổi';
EXEC InsertAppointment 120, 15, 1, '2025-03-07 11:00:00', N'Hoàn thành', N'Khám thai (Tuần 20)';
EXEC InsertAppointment 125, 30, 2, '2025-03-08 08:30:00', N'Hoàn thành', N'Khám Tim mạch';
EXEC InsertAppointment 130, 27, 1, '2025-03-10 14:30:00', N'Đã xác nhận', N'Trị mụn';
EXEC InsertAppointment 135, 6, 2, '2025-03-11 09:00:00', N'Đã xác nhận', N'Đau vai gáy';
EXEC InsertAppointment 140, 39, 1, '2025-03-12 10:30:00', N'Hoàn thành', N'Đọc kết quả xét nghiệm';
EXEC InsertAppointment 145, 11, 2, '2025-03-13 13:30:00', N'Hoàn thành', N'Tái khám Covid';
EXEC InsertAppointment 150, 49, 1, '2025-03-14 15:30:00', N'Hoàn thành', N'Tư vấn dinh dưỡng';
EXEC InsertAppointment 160, 3, 2, '2025-03-15 09:00:00', N'Hoàn thành', N'Tái khám Tiểu đường';
EXEC InsertAppointment 170, 8, 1, '2025-03-17 11:00:00', N'Hoàn thành', N'Khâu vết thương';
EXEC InsertAppointment 174, 40, 2, '2025-03-18 08:30:00', N'Đã xác nhận', N'Lấy máu xét nghiệm';
EXEC InsertAppointment 122, 43, 1, '2025-03-19 14:00:00', N'Đã xác nhận', N'Chụp MRI';
EXEC InsertAppointment 133, 45, 2, '2025-03-20 10:00:00', N'Đã xác nhận', N'Tư vấn thuốc';
EXEC InsertAppointment 144, 1, 1, '2025-03-21 15:00:00', N'Hoàn thành', N'Khám tổng quát';
EXEC InsertAppointment 155, 50, 2, '2025-03-22 11:00:00', N'Đã xác nhận', N'Tư vấn Dinh dưỡng';

--- Lô 3 (Hẹn 41-60, Lịch cho tương lai T11/2025, ID Bệnh nhân 81-174)
EXEC InsertAppointment 166, 16, 1, '2025-11-05 09:00:00', N'Đã xác nhận', N'Khám thai';
EXEC InsertAppointment 171, 19, 2, '2025-11-05 09:30:00', N'Đã xác nhận', N'Viêm tai giữa';
EXEC InsertAppointment 168, 23, 1, '2025-11-05 10:00:00', N'Đã xác nhận', N'Khám mắt định kỳ';
EXEC InsertAppointment 159, 26, 2, '2025-11-05 10:30:00', N'Đã xác nhận', N'Trám răng';
EXEC InsertAppointment 161, 29, 1, '2025-11-05 11:00:00', N'Đã xác nhận', N'Khám da';
EXEC InsertAppointment 152, 32, 2, '2025-11-05 13:30:00', N'Đã xác nhận', N'Đo điện tim';
EXEC InsertAppointment 143, 35, 1, '2025-11-05 14:00:00', N'Đã xác nhận', N'Khám phổi';
EXEC InsertAppointment 134, 38, 2, '2025-11-05 14:30:00', N'Đã xác nhận', N'Kiểm tra (Cấp cứu)';
EXEC InsertAppointment 126, 41, 1, '2025-11-05 15:00:00', N'Đã xác nhận', N'Lấy kết quả xét nghiệm';
EXEC InsertAppointment 117, 44, 2, '2025-11-05 15:30:00', N'Đã xác nhận', N'Siêu âm tuyến giáp';
EXEC InsertAppointment 108, 47, 1, '2025-11-05 16:00:00', N'Đã xác nhận', N'Lĩnh thuốc';
EXEC InsertAppointment 99, 50, 2, '2025-11-05 16:30:00', N'Đã xác nhận', N'Tư vấn giảm cân';
EXEC InsertAppointment 91, 1, 1, '2025-11-06 08:00:00', N'Đã xác nhận', N'Tái khám Nội';
EXEC InsertAppointment 104, 2, 2, '2025-11-06 08:30:00', N'Đã xác nhận', N'Khám lại';
EXEC InsertAppointment 113, 3, 1, '2025-11-06 09:00:00', N'Đã xác nhận', N'Đau đầu';
EXEC InsertAppointment 124, 4, 2, '2025-11-06 09:30:00', N'Đã xác nhận', N'Khám tổng quát';
EXEC InsertAppointment 132, 5, 1, '2025-11-06 10:00:00', N'Đã xác nhận', N'Kiểm tra vết mổ';
EXEC InsertAppointment 142, 6, 2, '2025-11-06 10:30:00', N'Đã xác nhận', N'Khám ngoại';
EXEC InsertAppointment 151, 7, 1, '2025-11-06 11:00:00', N'Đã xác nhận', N'Cắt chỉ';
EXEC InsertAppointment 153, 8, 2, '2025-11-06 11:30:00', N'Đã xác nhận', N'Hậu phẫu';
GO



--- Procedure Thêm Đơn thuốc (prescription)
CREATE PROCEDURE InsertPrescription
    @DoctorID INT,
    @PatientID INT,
    @RecordID INT,
    @Note NVARCHAR(MAX) = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM doctor WHERE user_id = @DoctorID)
    BEGIN
        RAISERROR(N'DoctorID %d không tồn tại.', 16, 1, @DoctorID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM patient WHERE user_id = @PatientID)
    BEGIN
        RAISERROR(N'PatientID %d không tồn tại.', 16, 1, @PatientID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM medical_record WHERE record_id = @RecordID)
    BEGIN
        RAISERROR(N'RecordID %d không tồn tại.', 16, 1, @RecordID);
        RETURN;
    END
    DECLARE @ExpectedDoctorID INT;
    DECLARE @ExpectedPatientID INT;

    SELECT @ExpectedDoctorID = doctor_id, @ExpectedPatientID = patient_id
    FROM medical_record
    WHERE record_id = @RecordID;

    IF @ExpectedDoctorID != @DoctorID OR @ExpectedPatientID != @PatientID
    BEGIN
        RAISERROR(N'Thông tin Bác sĩ (ID %d) hoặc Bệnh nhân (ID %d) không khớp với Bệnh án (RecordID %d).', 16, 1, @DoctorID, @PatientID, @RecordID);
        RETURN;
    END
    INSERT INTO prescription (doctor_id, patient_id, record_id, note)
    VALUES (@DoctorID, @PatientID, @RecordID, @Note);
END
GO

-- MR 1 (Viêm họng)
EXEC InsertPrescription 1, 81, 1, N'Uống thuốc sau khi ăn no. Hạn chế đồ lạnh.';
-- MR 2 (Gãy xương)
EXEC InsertPrescription 5, 82, 2, N'Uống thuốc giảm đau khi cần thiết, không quá 4 viên/ngày.';
-- MR 3 (Rối loạn nhịp tim)
EXEC InsertPrescription 30, 83, 3, N'Kê đơn thuốc điều hòa nhịp tim. Tái khám sau 1 tháng.';
-- MR 4 (Viêm đường tiết niệu)
EXEC InsertPrescription 13, 84, 4, N'Uống hết liều kháng sinh ngay cả khi đã hết triệu chứng.';
-- MR 5 (Viêm da)
EXEC InsertPrescription 27, 85, 5, N'Bôi kem 2 lần/ngày, lớp mỏng. Tránh nắng.';
-- MR 6 (Sốt virus)
EXEC InsertPrescription 9, 86, 6, N'Chỉ uống Paracetamol khi sốt trên 38.5 độ C.';
-- MR 7 (Sâu răng) - Không kê đơn
-- MR 8 (Cận thị)
EXEC InsertPrescription 21, 88, 8, N'Nhỏ mắt 2 lần/ngày để giảm khô mắt.';
-- MR 9 (Đau thượng vị)
EXEC InsertPrescription 36, 89, 9, N'Kê đơn thuốc giảm axit. Uống trước bữa ăn 30 phút.';
-- MR 10 (KSK tổng quát) - Không kê đơn
-- MR 11 (Tăng huyết áp)
EXEC InsertPrescription 31, 91, 11, N'Uống 1 viên vào buổi sáng. Đo huyết áp hàng ngày.';
-- MR 12 (Khám thai T12)
EXEC InsertPrescription 14, 92, 12, N'Bổ sung Sắt và Acid Folic hàng ngày.';
-- MR 13 (Viêm phế quản)
EXEC InsertPrescription 33, 93, 13, N'Xịt 2 lần khi cảm thấy khó thở.';
-- MR 14 (Nấm da)
EXEC InsertPrescription 28, 94, 14, N'Gội đầu 3 lần/tuần với dầu gội Nizoral.';
-- MR 15 (Nhổ răng)
EXEC InsertPrescription 25, 95, 15, N'Uống kháng sinh và giảm đau trong 5 ngày. Súc miệng nước muối.';
-- MR 16 (Viêm nha chu)
EXEC InsertPrescription 7, 101, 16, N'Súc miệng bằng dung dịch Chlorhexidine 2 lần/ngày.';
-- MR 17 (Viêm xoang)
EXEC InsertPrescription 18, 102, 17, N'Kê đơn kháng histamin và thuốc xịt mũi.';
-- MR 18 (Hen)
EXEC InsertPrescription 34, 103, 18, N'Tiếp tục dùng thuốc dự phòng Symbicort hàng ngày.';
-- MR 19 (Siêu âm) - Không kê đơn
-- MR 20 (Suy dinh dưỡng)
EXEC InsertPrescription 48, 110, 20, N'Bổ sung Kẽm (Gói) và Vitamin D3 (Nhỏ giọt).';
-- MR 21 (Viêm phổi)
EXEC InsertPrescription 10, 115, 21, N'Kê đơn kháng sinh liều cao (Augmentin 1g).';
-- MR 22 (Khám thai T20)
EXEC InsertPrescription 15, 120, 22, N'Bổ sung Canxi Sandoz 1 viên/ngày.';
-- MR 23 (Hở van tim) - Không kê đơn
-- MR 24 (Mụn)
EXEC InsertPrescription 27, 130, 24, N'Thuốc Isotretinoin 20mg. Cần XN máu hàng tháng. Tránh thai tuyệt đối.';
-- MR 25 (Đau vai gáy)
EXEC InsertPrescription 6, 135, 25, N'Kê đơn thuốc giãn cơ và giảm đau (Ibuprofen).';
-- MR 26 (KSK Xét nghiệm) - Không kê đơn
-- MR 27 (Sau Covid)
EXEC InsertPrescription 11, 145, 27, N'Kê đơn thuốc giảm ho thảo dược (Prospan).';
-- MR 28 (Tư vấn) - Không kê đơn
-- MR 29 (Tiểu đường)
EXEC InsertPrescription 3, 160, 29, N'Tiếp tục đơn Metformin 850mg. Tái khám 3 tháng.';
-- MR 30 (Chấn thương)
EXEC InsertPrescription 8, 170, 30, N'Kê đơn kháng sinh 5 ngày và Paracetamol giảm đau.';
GO


--- Procedure Thêm Chi tiết Đơn thuốc (prescription_detail)

CREATE PROCEDURE InsertPrescriptionDetail
    @PrescriptionID INT,
    @MedicationID INT,
    @Dosage NVARCHAR(50),      -- Ví dụ: '500mg'
    @Frequency NVARCHAR(50),   -- Ví dụ: '2 lần/ngày'
    @Duration NVARCHAR(50),    -- Ví dụ: '5 ngày'
    @Instructions NVARCHAR(255),
    @Restrictions NVARCHAR(MAX) = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM prescription WHERE prescription_id = @PrescriptionID)
    BEGIN
        RAISERROR(N'PrescriptionID %d không tồn tại trong bảng prescription.', 16, 1, @PrescriptionID);
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM medication WHERE medication_id = @MedicationID)
    BEGIN
        RAISERROR(N'MedicationID %d không tồn tại trong bảng medication.', 16, 1, @MedicationID);
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM prescription_detail WHERE prescription_id = @PrescriptionID AND medication_id = @MedicationID)
    BEGIN
        RAISERROR(N'Thuốc (ID %d) đã tồn tại trong Đơn thuốc (ID %d).', 16, 1, @MedicationID, @PrescriptionID);
        RETURN;
    END
    INSERT INTO prescription_detail (prescription_id, medication_id, dosage, frequency, duration, instructions, restrictions)
    VALUES (@PrescriptionID, @MedicationID, @Dosage, @Frequency, @Duration, @Instructions, @Restrictions);
END
GO

-- Đơn 1 (MR 1, Viêm họng): Paracetamol
EXEC InsertPrescriptionDetail 1, 1, N'500mg', N'2 lần/ngày', N'3 ngày', N'Uống sau khi ăn no', NULL;

-- Đơn 2 (MR 2, Gãy xương): Ibuprofen (Giảm đau)
EXEC InsertPrescriptionDetail 2, 2, N'400mg', N'3 lần/ngày', N'5 ngày', N'Uống sau khi ăn no', N'Không dùng nếu đau dạ dày';

-- Đơn 3 (MR 3, Rối loạn nhịp tim): Bisoprolol
EXEC InsertPrescriptionDetail 3, 14, N'5mg', N'1 lần/ngày', N'30 ngày', N'Uống vào buổi sáng', NULL;

-- Đơn 4 (MR 4, Viêm đường tiết niệu): Kháng sinh
EXEC InsertPrescriptionDetail 4, 80, N'500mg', N'2 lần/ngày', N'7 ngày', N'Uống Ciprofloxacin, uống nhiều nước', NULL;

-- Đơn 5 (MR 5, Viêm da): Kem bôi
EXEC InsertPrescriptionDetail 5, 84, N'1%', N'2 lần/ngày', N'10 ngày', N'Bôi lớp mỏng lên vùng da bị ảnh hưởng', N'Chỉ dùng ngoài da';

-- Đơn 6 (MR 6, Sốt virus): Hạ sốt
EXEC InsertPrescriptionDetail 6, 1, N'500mg', N'Khi sốt > 38.5 độ', N'3 ngày', N'Cách nhau 4-6 tiếng', NULL;

-- Đơn 7 (MR 8, Cận thị): Nhỏ mắt
EXEC InsertPrescriptionDetail 7, 82, N'0.9%', N'2 lần/ngày', N'30 ngày', N'Nhỏ mỗi bên 1 giọt', NULL;

-- Đơn 8 (MR 9, Đau thượng vị): Thuốc dạ dày
EXEC InsertPrescriptionDetail 8, 23, N'20mg', N'1 lần/ngày', N'14 ngày', N'Uống trước bữa ăn sáng 30 phút', NULL;

-- Đơn 9 (MR 11, Tăng huyết áp): Amlodipine
EXEC InsertPrescriptionDetail 9, 11, N'5mg', N'1 lần/ngày', N'30 ngày', N'Uống vào buổi sáng', NULL;

-- Đơn 10 (MR 12, Khám thai T12): Sắt và Acid Folic
EXEC InsertPrescriptionDetail 10, 68, N'5mg', N'1 lần/ngày', N'30 ngày', N'Uống Acid Folic', NULL;
EXEC InsertPrescriptionDetail 10, 69, N'10ml', N'1 lần/ngày', N'30 ngày', N'Uống sắt (Ferup)', NULL;

-- Đơn 11 (MR 13, Viêm phế quản): Thuốc xịt
EXEC InsertPrescriptionDetail 11, 19, N'100mcg', N'2 xịt/lần', N'Khi khó thở', N'Xịt Salbutamol khi lên cơn hen', NULL;

-- Đơn 12 (MR 14, Nấm da): Dầu gội
EXEC InsertPrescriptionDetail 12, 85, N'2%', N'3 lần/tuần', N'4 tuần', N'Gội và giữ 5 phút trước khi xả sạch', NULL;

-- Đơn 13 (MR 15, Nhổ răng): Kháng sinh + Giảm đau
EXEC InsertPrescriptionDetail 13, 8, N'500mg', N'3 lần/ngày', N'5 ngày', N'Uống kháng sinh Amoxicillin', NULL;
EXEC InsertPrescriptionDetail 13, 1, N'500mg', N'3 lần/ngày', N'3 ngày', N'Uống Paracetamol nếu đau', NULL;

-- Đơn 14 (MR 16, Viêm nha chu): Súc miệng
EXEC InsertPrescriptionDetail 14, 89, N'0.2%', N'2 lần/ngày', N'7 ngày', N'Súc miệng Chlorhexidine sau khi đánh răng', NULL;

-- Đơn 15 (MR 17, Viêm xoang): Kháng histamin + Xịt mũi
EXEC InsertPrescriptionDetail 15, 83, N'10mg', N'1 lần/ngày', N'7 ngày', N'Uống Loratadine vào buổi tối', NULL;
EXEC InsertPrescriptionDetail 15, 78, N'0.1%', N'2 lần/ngày', N'5 ngày', N'Xịt mũi Xylometazoline (Không dùng quá 5 ngày)', NULL;

-- Đơn 16 (MR 18, Hen): Thuốc dự phòng
EXEC InsertPrescriptionDetail 16, 20, N'160/4.5mcg', N'2 lần/ngày', N'30 ngày', N'Dùng Symbicort đều đặn sáng/tối', NULL;

-- Đơn 17 (MR 20, Suy dinh dưỡng): Vi chất
EXEC InsertPrescriptionDetail 17, 61, N'70mg/5ml', N'1 ống/ngày', N'30 ngày', N'Bổ sung Kẽm (Siro)', NULL;
EXEC InsertPrescriptionDetail 17, 63, N'400 IU', N'1 giọt/ngày', N'30 ngày', N'Bổ sung Vitamin D3', NULL;

-- Đơn 18 (MR 21, Viêm phổi): Kháng sinh
EXEC InsertPrescriptionDetail 18, 79, N'1g', N'2 lần/ngày', N'7 ngày', N'Uống Augmentin 1g', N'Uống ngay đầu bữa ăn';

-- Đơn 19 (MR 22, Khám thai T20): Canxi
EXEC InsertPrescriptionDetail 19, 110, N'500mg', N'1 lần/ngày', N'30 ngày', N'Uống Canxi Sandoz (Sủi)', NULL;

-- Đơn 20 (MR 24, Mụn): Isotretinoin
EXEC InsertPrescriptionDetail 20, 88, N'20mg', N'1 lần/ngày', N'30 ngày', N'Uống Isotretinoin sau bữa ăn', N'Nguy cơ dị tật thai nhi. Tránh thai tuyệt đối.';

-- Đơn 21 (MR 25, Đau vai gáy): Giảm đau + Giãn cơ
EXEC InsertPrescriptionDetail 21, 2, N'400mg', N'2 lần/ngày', N'5 ngày', N'Uống Ibuprofen sau ăn', NULL;
-- (Giả sử có thêm thuốc giãn cơ Mydocalm, ID 114)
-- EXEC InsertPrescriptionDetail 21, 114, N'150mg', N'2 lần/ngày', N'5 ngày', N'Thuốc giãn cơ', NULL;

-- Đơn 22 (MR 27, Sau Covid): Thảo dược
EXEC InsertPrescriptionDetail 22, 64, N'5ml', N'3 lần/ngày', N'7 ngày', N'Siro ho Prospan', NULL;

-- Đơn 23 (MR 29, Tiểu đường): Metformin
EXEC InsertPrescriptionDetail 23, 4, N'850mg', N'2 lần/ngày', N'90 ngày', N'Uống Metformin sau bữa ăn', NULL;

-- Đơn 24 (MR 30, Chấn thương): Kháng sinh + Giảm đau
EXEC InsertPrescriptionDetail 24, 8, N'500mg', N'3 lần/ngày', N'5 ngày', N'Uống Amoxicillin', NULL;
EXEC InsertPrescriptionDetail 24, 1, N'500mg', N'Khi đau', N'3 ngày', N'Paracetamol (Nếu đau)', NULL;
GO

---------------------------------------------------------------------
-- 6. QUẢN LÝ TÀI CHÍNH VÀ THANH TOÁN
---------------------------------------------------------------------

--- Procedure Thêm Hóa đơn (invoice)
CREATE PROCEDURE InsertInvoice
    @RecordID INT,
    @IssuedAt DATETIME,
    @Status NVARCHAR(20) = N'Chưa thanh toán',
    @TaxStatus NVARCHAR(20) = N'Chưa thu',
    @PaidAt DATETIME = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM medical_record WHERE record_id = @RecordID)
    BEGIN
        RAISERROR(N'RecordID %d không tồn tại.', 16, 1, @RecordID);
        RETURN;
    END
    DECLARE @StartDate DATETIME;
    SELECT @StartDate = start_date FROM medical_record WHERE record_id = @RecordID;
    IF @IssuedAt < @StartDate
    BEGIN
        RAISERROR(N'Ngày xuất hóa đơn không thể trước ngày bắt đầu bệnh án.', 16, 1);
        RETURN;
    END
    IF @Status = N'Đã thanh toán' AND @PaidAt IS NULL
    BEGIN
        SET @PaidAt = @IssuedAt; 
    END
    IF @Status = N'Chưa thanh toán' AND @PaidAt IS NOT NULL
    BEGIN
        RAISERROR(N'Hóa đơn "Chưa thanh toán" không thể có ngày PaidAt.', 16, 1);
        RETURN;
    END
    INSERT INTO invoice (record_id, issued_at, paid_at, status, tax_status, total_amount)
    VALUES (@RecordID, @IssuedAt, @PaidAt, @Status, @TaxStatus, 0); 
END
GO
-- MR 1 (Hoàn thành: 2023-01-15)
EXEC InsertInvoice 1, '2023-01-15', N'Đã thanh toán', N'Đã thu', '2023-01-15';
-- MR 4 (Hoàn thành: 2023-03-08)
EXEC InsertInvoice 4, '2023-03-08', N'Đã thanh toán', N'Đã thu', '2023-03-08';
-- MR 5 (Hoàn thành: 2022-09-22)
EXEC InsertInvoice 5, '2022-09-22', N'Đã thanh toán', N'Đã thu', '2022-09-22';
-- MR 6 (Hoàn thành: 2024-01-25)
EXEC InsertInvoice 6, '2024-01-25', N'Đã thanh toán', N'Đã thu', '2024-01-25';
-- MR 8 (Hoàn thành: 2025-01-15)
EXEC InsertInvoice 8, '2025-01-15', N'Đã thanh toán', N'Đã thu', '2025-01-15';
-- MR 10 (Hoàn thành: 2023-07-30)
EXEC InsertInvoice 10, '2023-07-30', N'Đã thanh toán', N'Đã thu', '2023-07-30';
-- MR 12 (Hoàn thành: 2024-09-01)
EXEC InsertInvoice 12, '2024-09-01', N'Đã thanh toán', N'Đã thu', '2024-09-01';
-- MR 13 (Hoàn thành: 2023-10-17)
EXEC InsertInvoice 13, '2023-10-17', N'Đã thanh toán', N'Đã thu', '2023-10-17';
-- MR 14 (Hoàn thành: 2022-09-10)
EXEC InsertInvoice 14, '2022-09-10', N'Đã thanh toán', N'Đã thu', '2022-09-10';
-- MR 15 (Hoàn thành: 2024-02-22)
EXEC InsertInvoice 15, '2024-02-22', N'Đã thanh toán', N'Đã thu', '2024-02-22';
-- MR 16 (Hoàn thành: 2023-05-25)
EXEC InsertInvoice 16, '2023-05-25', N'Đã thanh toán', N'Đã thu', '2023-05-25';
-- MR 18 (Hoàn thành: 2022-10-30)
EXEC InsertInvoice 18, '2022-10-30', N'Đã thanh toán', N'Đã thu', '2022-10-30';
-- MR 19 (Hoàn thành: 2025-01-10)
EXEC InsertInvoice 19, '2025-01-10', N'Đã thanh toán', N'Đã thu', '2025-01-10';
-- MR 22 (Hoàn thành: 2024-03-10)
EXEC InsertInvoice 22, '2024-03-10', N'Đã thanh toán', N'Đã thu', '2024-03-10';
-- MR 23 (Hoàn thành: 2022-07-07)
EXEC InsertInvoice 23, '2022-07-07', N'Đã thanh toán', N'Đã thu', '2022-07-07';
-- MR 25 (Hoàn thành: 2024-11-17)
EXEC InsertInvoice 25, '2024-11-17', N'Chưa thanh toán', N'Chưa thu', NULL;
-- MR 26 (Hoàn thành: 2023-08-30)
EXEC InsertInvoice 26, '2023-08-30', N'Đã thanh toán', N'Đã thu', '2023-08-30';
-- MR 27 (Hoàn thành: 2022-01-27)
EXEC InsertInvoice 27, '2022-01-27', N'Đã thanh toán', N'Đã thu', '2022-01-27';
-- MR 28 (Hoàn thành: 2024-12-01)
EXEC InsertInvoice 28, '2024-12-01', N'Chưa thanh toán', N'Chưa thu', NULL;
-- MR 29 (Hoàn thành: 2023-09-09)
EXEC InsertInvoice 29, '2023-09-09', N'Đã thanh toán', N'Đã thu', '2023-09-09';
-- MR 30 (Hoàn thành: 2025-03-17)
EXEC InsertInvoice 30, '2025-03-17', N'Đã thanh toán', N'Đã thu', '2025-03-17';
GO


--- Procedure Thêm Giao dịch (transactions)
CREATE PROCEDURE InsertTransaction
    @InvoiceID INT,
    @Amount DECIMAL(12, 2),
    @PaymentMethod NVARCHAR(20),
    @Status NVARCHAR(20) = N'Thành công',
    @Note NVARCHAR(MAX) = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM invoice WHERE invoice_id = @InvoiceID)
    BEGIN
        RAISERROR(N'InvoiceID %d không tồn tại.', 16, 1, @InvoiceID);
        RETURN;
    END
    IF @Amount <= 0
    BEGIN
        RAISERROR(N'Số tiền (Amount) phải lớn hơn 0.', 16, 1);
        RETURN;
    END
    INSERT INTO transactions (invoice_id, amount, payment_method, status, note)
    VALUES (@InvoiceID, @Amount, @PaymentMethod, @Status, @Note);
    IF @Status = N'Thành công'
    BEGIN
        UPDATE invoice
        SET 
            status = N'Đã thanh toán',
            paid_at = GETDATE()
        WHERE 
            invoice_id = @InvoiceID;
        
        PRINT N'Đã ghi nhận giao dịch và cập nhật Hóa đơn (ID ' + CAST(@InvoiceID AS VARCHAR) + ') sang "Đã thanh toán".';
    END
END
GO
-- Hóa đơn 1 (350k)
EXEC InsertTransaction 1, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 2 (600k)
EXEC InsertTransaction 2, 600000.00, N'Chuyển khoản', N'Thành công', NULL;
-- Hóa đơn 3 (350k)
EXEC InsertTransaction 3, 350000.00, N'Quẹt thẻ', N'Thành công', NULL;
-- Hóa đơn 4 (600k)
EXEC InsertTransaction 4, 600000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 5 (350k)
EXEC InsertTransaction 5, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 6 (750k)
EXEC InsertTransaction 6, 750000.00, N'Quẹt thẻ', N'Thành công', NULL;
-- Hóa đơn 7 (600k)
EXEC InsertTransaction 7, 600000.00, N'Chuyển khoản', N'Thành công', NULL;
-- Hóa đơn 8 (350k)
EXEC InsertTransaction 8, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 9 (350k)
EXEC InsertTransaction 9, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 10 (350k)
EXEC InsertTransaction 10, 350000.00, N'Quẹt thẻ', N'Thành công', NULL;
-- Hóa đơn 11 (350k)
EXEC InsertTransaction 11, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 12 (350k)
EXEC InsertTransaction 12, 350000.00, N'Chuyển khoản', N'Thành công', NULL;
-- Hóa đơn 13 (200k)
EXEC InsertTransaction 13, 200000.00, N'Quẹt thẻ', N'Thành công', NULL;
-- Hóa đơn 14 (350k)
EXEC InsertTransaction 14, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 15 (350k)
EXEC InsertTransaction 15, 350000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 17 (250k)
EXEC InsertTransaction 17, 250000.00, N'Quẹt thẻ', N'Thành công', NULL;
-- Hóa đơn 18 (600k)
EXEC InsertTransaction 18, 600000.00, N'Tiền mặt', N'Thành công', NULL;
-- Hóa đơn 20 (600k)
EXEC InsertTransaction 20, 600000.00, N'Chuyển khoản', N'Thành công', NULL;
-- Hóa đơn 21 (350k)
EXEC InsertTransaction 21, 350000.00, N'Quẹt thẻ', N'Thành công', NULL;
GO

--- Procedure Thêm Yêu cầu Xét nghiệm (lab_new)
CREATE PROCEDURE InsertLabOrderNew
    @DoctorID INT,
    @RecordID INT,
    @ServiceID INT,
    @OrderedAt DATETIME,
    @Priority NVARCHAR(10) = N'Normal',
    @Status NVARCHAR(30) = N'Chờ lấy mẫu',
    @ResultText NVARCHAR(MAX) = NULL,
    @ReportedAt DATETIME = NULL
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM doctor WHERE user_id = @DoctorID) BEGIN RAISERROR(N'DoctorID không tồn tại.', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM medical_record WHERE record_id = @RecordID) BEGIN RAISERROR(N'RecordID không tồn tại.', 16, 1); RETURN; END
    IF NOT EXISTS (SELECT 1 FROM service_catalog WHERE service_id = @ServiceID) BEGIN RAISERROR(N'ServiceID không tồn tại.', 16, 1); RETURN; END
    
    INSERT INTO lab (doctor_id, record_id, service_id, ordered_at, priority, status, result_text, reported_at)
    VALUES (@DoctorID, @RecordID, @ServiceID, @OrderedAt, @Priority, @Status, @ResultText, @ReportedAt);
END
GO

-- CHÈN YÊU CẦU LAB (Thay thế EXEC Lab cũ)
EXEC InsertLabOrderNew 30, 3, 3, '2025-05-21 08:00:00', N'Thường', N'Chờ lấy mẫu', NULL, NULL;
EXEC InsertLabOrderNew 13, 4, 3, '2025-03-02 09:15:00', N'Thường', N'Đã có kết quả', N'Bạch cầu (LEU): 25 cell/uL (CAO); Hồng cầu (BLD): 5 cell/uL.', '2025-03-03 10:00:00';
EXEC InsertLabOrderNew 9, 6, 3, '2025-01-21 10:30:00', N'Gấp', N'Đã có kết quả', N'WBC: 3.5 G/L (THẤP); CRP: 15.0 mg/L (CAO). Nghi ngờ Sốt virus/Có viêm.', '2025-01-21 15:00:00';
EXEC InsertLabOrderNew 36, 9, 8, '2024-08-05 11:00:00', N'Thường', N'Đang xử lý', N'Viêm trợt hang vị. Dương tính H.Pylori.', NULL;
EXEC InsertLabOrderNew 4, 10, 3, '2023-07-30 08:30:00', N'Thường', N'Hoàn thành', N'Glucose: 5.1 mmol/L; Cholesterol total: 5.8 mmol/L (CAO). Rối loạn mỡ máu.', '2023-07-30 14:00:00';
EXEC InsertLabOrderNew 31, 11, 3, '2022-04-10 14:00:00', N'Thường', N'Hoàn thành', N'Cholesterol total: 6.5 mmol/L (CAO); Creatinine: 90 umol/L.', '2022-04-12 09:00:00';
EXEC InsertLabOrderNew 14, 12, 3, '2024-09-01 10:00:00', N'Thường', N'Hoàn thành', N'PAPP-A: 1.1 MoM; HGB: 11.5 g/dL (THẤP). Thiếu máu nhẹ.', '2024-09-01 13:00:00';
EXEC InsertLabOrderNew 18, 17, 6, '2024-04-20 15:00:00', N'Thường', N'Đang xử lý', N'Kết luận: Dày niêm mạc xoang hàm hai bên.', '2024-04-21 10:00:00';
EXEC InsertLabOrderNew 42, 19, 4, '2025-01-10 11:30:00', N'Thường', N'Hoàn thành', N'Kết luận: Gan nhiễm mỡ độ 1. Các cơ quan khác bình thường.', '2025-01-10 12:30:00';
EXEC InsertLabOrderNew 48, 20, 3, '2024-06-15 09:00:00', N'Thường', N'Chờ lấy mẫu', NULL, NULL;
EXEC InsertLabOrderNew 10, 21, 5, '2023-11-20 16:00:00', N'Gấp', N'Đang xử lý', N'Kết luận X-quang: Hình ảnh đám mờ thùy dưới phổi phải, theo dõi viêm phổi. WBC: 14.2 G/L (CAO).', NULL;
EXEC InsertLabOrderNew 6, 25, 5, '2024-11-15 10:00:00', N'Thường', N'Hoàn thành', N'Kết luận: Hình ảnh thoái hóa cột sống cổ C4-C5.', '2024-11-16 11:30:00';
EXEC InsertLabOrderNew 39, 26, 3, '2023-08-30 11:00:00', N'Thường', N'Hoàn thành', N'Cholesterol total: 7.1 mmol/L (CAO); AST: 65 U/L (CAO); ALT: 70 U/L (CAO).', '2023-08-30 15:00:00';
EXEC InsertLabOrderNew 11, 27, 5, '2022-01-20 14:30:00', N'Thường', N'Hoàn thành', N'Kết luận: Phổi không tổn thương.', '2022-01-20 15:30:00';
EXEC InsertLabOrderNew 3, 29, 3, '2023-09-09 09:30:00', N'Thường', N'Hoàn thành', N'HbA1c: 6.8% (CAO); Glucose đói: 7.5 mmol/L (CAO). Kiểm soát đường huyết chưa tốt.', '2023-09-09 11:00:00';
GO

---------------------------------------------------------------------
-- 7. TRIGGER: Tự động tính Total Amount cho Invoice
---------------------------------------------------------------------
-- Trigger chạy sau khi có sự thay đổi trên invoice_detail để cập nhật invoice.total_amount
CREATE TRIGGER trg_UpdateInvoiceTotalAmount
ON invoice_detail
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Xác định tất cả Invoice_ID bị ảnh hưởng từ các thao tác INSERT/UPDATE/DELETE
    DECLARE @AffectedInvoiceIDs TABLE (invoice_id INT);

    INSERT INTO @AffectedInvoiceIDs (invoice_id)
    SELECT DISTINCT invoice_id FROM Inserted
    UNION
    SELECT DISTINCT invoice_id FROM Deleted;

    -- Cập nhật total_amount trong bảng invoice cho các ID bị ảnh hưởng
    UPDATE i
    SET total_amount = ISNULL((
        SELECT SUM(id.quantity * id.unit_price) 
        FROM invoice_detail id
        WHERE id.invoice_id = i.invoice_id
    ), 0.00)
    FROM invoice i
    JOIN @AffectedInvoiceIDs a ON i.invoice_id = a.invoice_id;
END
GO

---------------------------------------------------------------------
-- CHÈN DỮ LIỆU MẪU VÀO INVOICE_DETAIL (ĐỂ KÍCH HOẠT TRIGGER)
---------------------------------------------------------------------

-- Hóa đơn 1 (MR 1: Khám chuyên khoa (Service ID 2, 350k) + Paracetamol (Medication ID 1, 5k))
INSERT INTO invoice_detail (invoice_id, item_type, item_id, quantity, unit_price) VALUES
(1, N'Service', 2, 1, 350000.00), -- Khám chuyên khoa
(1, N'Medication', 1, 6, 5000.00);  -- Paracetamol

-- Hóa đơn 2 (MR 4: Khám chuyên khoa (ID 2, 350k) + Xét nghiệm (ID 3, 250k) + Ciprofloxacin (ID 80, 8k))
INSERT INTO invoice_detail (invoice_id, item_type, item_id, quantity, unit_price) VALUES
(2, N'Service', 2, 1, 350000.00), -- Khám chuyên khoa
(2, N'Service', 3, 1, 250000.00), -- Xét nghiệm
(2, N'Medication', 80, 14, 8000.00); -- Ciprofloxacin

-- Hóa đơn 8 (MR 13: Khám chuyên khoa (ID 2, 350k))
INSERT INTO invoice_detail (invoice_id, item_type, item_id, quantity, unit_price) VALUES
(8, N'Service', 2, 1, 350000.00); 
GO

SELECT invoice_id, total_amount, status FROM invoice WHERE invoice_id IN (1, 2, 8);


---------------------------------------------------------------------
-- 8. VIEWS & INDEXES (BÁO CÁO & TỐI ƯU HIỆU SUẤT)
---------------------------------------------------------------------

--- View 1: Hiệu suất Bác sĩ
DROP VIEW IF EXISTS v_DoctorPerformance;
GO
CREATE VIEW v_DoctorPerformance
AS
SELECT
    ua.full_name AS DoctorName,
    dpt.department_name AS Department,
    sp.name AS Specialty,
    COUNT(mr.record_id) AS TotalMedicalRecords,
    SUM(CASE WHEN inv.status = N'Đã thanh toán' THEN 1 ELSE 0 END) AS TotalPaidInvoices,
    SUM(CASE WHEN inv.status = N'Chưa thanh toán' THEN 1 ELSE 0 END) AS TotalUnpaidInvoices,
    ISNULL(SUM(inv.total_amount), 0.00) AS TotalRevenue
FROM
    user_account ua
JOIN
    doctor doc ON ua.user_id = doc.user_id
JOIN
    department dpt ON doc.department_id = dpt.department_id
JOIN
    specialty sp ON doc.specialty_id = sp.specialty_id
LEFT JOIN
    medical_record mr ON doc.user_id = mr.doctor_id
LEFT JOIN
    invoice inv ON mr.record_id = inv.record_id
GROUP BY
    ua.full_name, dpt.department_name, sp.name;
GO

--- View 2: Chi tiết Bệnh án và Chi phí (CÓ KẾT NỐI VỚI INVOICE_DETAIL MỚI)
DROP VIEW IF EXISTS v_PatientRecordDetail;
GO
CREATE VIEW v_PatientRecordDetail
AS
SELECT
    mr.record_id,
    p_ua.full_name AS PatientName,
    d_ua.full_name AS DoctorName,
    mr.diagnosis,
    inv.invoice_id,
    inv.total_amount,
    inv.status AS InvoiceStatus,
    id.item_type,
    id.item_id,
    id.quantity,
    id.unit_price,
    (id.quantity * id.unit_price) AS LineTotal,
    trans.payment_method,
    trans.transactions_date
FROM
    medical_record mr
JOIN
    user_account p_ua ON mr.patient_id = p_ua.user_id
JOIN
    user_account d_ua ON mr.doctor_id = d_ua.user_id
LEFT JOIN
    invoice inv ON mr.record_id = inv.record_id
LEFT JOIN
    invoice_detail id ON inv.invoice_id = id.invoice_id  -- KẾT NỐI VỚI BẢNG MỚI
LEFT JOIN
    transactions trans ON inv.invoice_id = trans.invoice_id;
GO


-- Index trên cột Role
DROP INDEX IF EXISTS idx_user_account_role ON user_account;
CREATE NONCLUSTERED INDEX idx_user_account_role ON user_account (role);
GO

-- Index trên patient_id và start_date
DROP INDEX IF EXISTS idx_medical_record_patient_date ON medical_record;
CREATE NONCLUSTERED INDEX idx_medical_record_patient_date ON medical_record (patient_id, start_date DESC);
GO

-- Index trên doctor_id và appointment_date
DROP INDEX IF EXISTS idx_appointment_doctor_date ON appointment;
CREATE NONCLUSTERED INDEX idx_appointment_doctor_date ON appointment (doctor_id, appointment_date);
GO

-- Index trên record_id và status trong bảng lab
DROP INDEX IF EXISTS idx_lab_record_status ON lab;
CREATE NONCLUSTERED INDEX idx_lab_record_status ON lab (record_id, status);
GO

