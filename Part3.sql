DROP PROCEDURE IF EXISTS DispenseMedication;
DROP TABLE IF EXISTS Patient_Invoices;
DROP TABLE IF EXISTS Inventory;
DROP TABLE IF EXISTS Medications;
DROP TABLE IF EXISTS Patients;

CREATE TABLE Patients (
    patient_id  INT          NOT NULL PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL
);

CREATE TABLE Medications (
    medication_id   INT            NOT NULL PRIMARY KEY,
    medication_name VARCHAR(100)   NOT NULL,
    unit_price      DECIMAL(18,2)  NOT NULL
);

CREATE TABLE Inventory (
    medication_id INT NOT NULL PRIMARY KEY,
    quantity      INT NOT NULL DEFAULT 0,
    CONSTRAINT chk_qty CHECK (quantity >= 0),
    FOREIGN KEY (medication_id) REFERENCES Medications(medication_id)
);

CREATE TABLE Patient_Invoices (
    invoice_id  INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
    patient_id  INT           NOT NULL,
    total_debt  DECIMAL(18,2) NOT NULL DEFAULT 0.00,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

INSERT INTO Patients VALUES
(1, 'Nguyen Van An'),
(2, 'Tran Thi Binh');

INSERT INTO Medications VALUES
(101, 'Paracetamol 500mg', 5000.00),
(102, 'Amoxicillin 500mg', 12000.00);

INSERT INTO Inventory VALUES
(101, 50),
(102, 5);

INSERT INTO Patient_Invoices (patient_id, total_debt) VALUES
(1, 0.00),
(2, 0.00);

DELIMITER //

CREATE PROCEDURE DispenseMedication(
    IN  p_patient_id    INT,
    IN  p_medication_id INT,
    IN  p_quantity      INT,
    OUT p_status        VARCHAR(100)
)
BEGIN
    DECLARE v_current_qty  INT;
    DECLARE v_unit_price   DECIMAL(18,2);
    DECLARE v_total_cost   DECIMAL(18,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'That bai: Loi he thong, giao dich da duoc hoan tac.';
    END;

    IF p_quantity <= 0 THEN
        SET p_status = 'That bai: So luong phai lon hon 0.';
        LEAVE proc;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Patients WHERE patient_id = p_patient_id) THEN
        SET p_status = 'That bai: Benh nhan khong ton tai.';
        LEAVE proc;
    END IF;

    SELECT quantity  INTO v_current_qty FROM Inventory    WHERE medication_id = p_medication_id FOR UPDATE;
    SELECT unit_price INTO v_unit_price  FROM Medications  WHERE medication_id = p_medication_id;

    IF v_current_qty IS NULL THEN
        SET p_status = 'That bai: Ma thuoc khong ton tai.';
        LEAVE proc;
    END IF;

    IF v_current_qty < p_quantity THEN
        SET p_status = 'Loi: So luong ton kho khong du.';
        LEAVE proc;
    END IF;

    SET v_total_cost = p_quantity * v_unit_price;

    START TRANSACTION;

        UPDATE Inventory
           SET quantity = quantity - p_quantity
         WHERE medication_id = p_medication_id;

        UPDATE Patient_Invoices
           SET total_debt = total_debt + v_total_cost
         WHERE patient_id = p_patient_id;

    COMMIT;

    SET p_status = 'Da cap phat thanh cong.';
END //

DELIMITER ;

CALL DispenseMedication(1, 101, 10, @status);
SELECT @status AS ket_qua;
SELECT medication_id, quantity FROM Inventory WHERE medication_id = 101;
SELECT patient_id, total_debt  FROM Patient_Invoices WHERE patient_id = 1;

CALL DispenseMedication(2, 102, 20, @status);
SELECT @status AS ket_qua;
SELECT medication_id, quantity FROM Inventory WHERE medication_id = 102;
SELECT patient_id, total_debt  FROM Patient_Invoices WHERE patient_id = 2;
