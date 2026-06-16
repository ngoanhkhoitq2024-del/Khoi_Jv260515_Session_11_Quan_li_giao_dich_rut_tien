CREATE TABLE accounts (
    account_id    SERIAL PRIMARY KEY,
    customer_name VARCHAR(100),
    balance       NUMERIC(12, 2)
);

CREATE TABLE transactions (
    trans_id   SERIAL PRIMARY KEY,
    account_id INT REFERENCES accounts (account_id),
    amount     NUMERIC(12, 2),
    trans_type VARCHAR(20), -- 'WITHDRAW' hoặc 'DEPOSIT'
    created_at TIMESTAMP DEFAULT NOW()
);
INSERT INTO accounts (customer_name, balance)
VALUES ('Nguyen Van A', 1000.00),
       ('Nguyen Van B', 500.00);

-- Ví dụ rút 200.00
--Kiểm tra balance của tài khoản
DO $$
    DECLARE
        p_balance NUMERIC(12,2);
BEGIN
    SELECT balance INTO p_balance FROM accounts WHERE customer_name = 'Nguyen Van A';
    IF p_balance < 200 THEN
       RAISE EXCEPTION 'Số dư tk không đủ';
    END IF;
    --Nếu đủ, trừ số dư và ghi vào bảng transactions
    UPDATE accounts
    SET balance = balance - 200
    WHERE customer_name = 'Nguyen Van A';

    INSERT INTO transactions(account_id, amount, trans_type)
    VALUES ((SELECT account_id FROM accounts WHERE customer_name = 'Nguyen Van A'),
            200, 'Rút tiền');
    EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Có lỗi xảy ra! Hệ thống tự động ROLLBACK. Lỗi: %', SQLERRM;
END;
$$;

SELECT * FROM accounts;
SELECT * FROM transactions;

-- Mô phỏng lỗi
DO $$
    DECLARE
        p_balance NUMERIC(12,2);
    BEGIN
        SELECT balance INTO p_balance FROM accounts WHERE customer_name = 'Nguyen Van A';
        IF p_balance < 200 THEN
            RAISE EXCEPTION 'Số dư tk không đủ';
        END IF;
        --Nếu đủ, trừ số dư và ghi vào bảng transactions
        UPDATE accounts
        SET balance = balance - 200
        WHERE customer_name = 'Nguyen Van A';

        INSERT INTO transactions(account_id, amount, trans_type)
        VALUES (30,200,'Rút tiền');
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Có lỗi xảy ra! Hệ thống tự động ROLLBACK. Lỗi: %', SQLERRM;
            RAISE;
    END;
$$;

/* Viết Transaction thực hiện rút tiền
Bắt đầu BEGIN;
Kiểm tra balance của tài khoản
Nếu đủ, trừ số dư và ghi vào bảng transactions
Nếu bất kỳ bước nào thất bại → ROLLBACK;
Nếu thành công → COMMIT;

Mô phỏng lỗi
Cố ý chèn lỗi trong bước ghi log (ví dụ nhập sai account_id trong bảng transactions)
Quan sát và chứng minh rằng sau khi ROLLBACK, số dư vẫn không thay đổi

Kiểm tra tính toàn vẹn dữ liệu
Chạy Transaction nhiều lần, đảm bảo rằng mỗi bản ghi trong transactions tương ứng đúng với một thay đổi balance
*/