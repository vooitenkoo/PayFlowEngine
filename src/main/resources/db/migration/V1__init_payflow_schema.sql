CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Currencies
CREATE TABLE currencies (
    id              BIGSERIAL PRIMARY KEY,
    code            VARCHAR(3)  NOT NULL UNIQUE,
    symbol          VARCHAR(8)  NOT NULL,
    precision       SMALLINT    NOT NULL CHECK (precision BETWEEN 0 AND 8),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Users & profile
CREATE TABLE users (
    id             UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email          VARCHAR(255) NOT NULL UNIQUE,
    password_hash  VARCHAR(255) NOT NULL,
    role           VARCHAR(16)  NOT NULL CHECK (role IN ('USER', 'ADMIN')),
    status         VARCHAR(16)  NOT NULL CHECK (status IN ('ACTIVE', 'BANNED')),
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE profiles (
    user_id     UUID PRIMARY KEY,
    first_name  VARCHAR(64)    NOT NULL,
    last_name   VARCHAR(64)    NOT NULL,
    phone       VARCHAR(32)    NOT NULL UNIQUE,
    kyc_status  VARCHAR(16)    NOT NULL CHECK (kyc_status IN ('PENDING', 'VERIFIED', 'REJECTED')),
    birth_date  DATE,
    country     CHAR(2),
    created_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_profiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Accounts & payment methods
CREATE TABLE accounts (
    id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID,
    currency_id  BIGINT       NOT NULL,
    balance      NUMERIC(26,6) NOT NULL DEFAULT 0,
    type         VARCHAR(16)  NOT NULL CHECK (type IN ('CLIENT', 'SYSTEM')),
    version      BIGINT       NOT NULL DEFAULT 0,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_accounts_user FOREIGN KEY (user_id) REFERENCES users(id),
    CONSTRAINT fk_accounts_currency FOREIGN KEY (currency_id) REFERENCES currencies(id)
);

CREATE INDEX idx_accounts_user_currency ON accounts (user_id, currency_id);

CREATE TABLE payment_methods (
    id             BIGSERIAL PRIMARY KEY,
    user_id        UUID        NOT NULL,
    type           VARCHAR(16) NOT NULL CHECK (type IN ('CARD', 'IBAN')),
    masked_number  VARCHAR(32) NOT NULL,
    meta_json      JSONB,
    is_default     BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_payment_methods_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Idempotency support
CREATE TABLE idempotency_keys (
    id               BIGSERIAL PRIMARY KEY,
    idempotency_key  VARCHAR(128) NOT NULL UNIQUE,
    request_hash     CHAR(64)     NOT NULL,
    response_payload JSONB,
    owner_user_id    UUID,
    expires_at       TIMESTAMPTZ,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_idempotency_owner FOREIGN KEY (owner_user_id) REFERENCES users(id)
);

-- Merchants
CREATE TABLE merchants (
    id          BIGSERIAL PRIMARY KEY,
    name        VARCHAR(128) NOT NULL,
    account_id  UUID         NOT NULL,
    category    VARCHAR(64),
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
    metadata    JSONB,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_merchants_account FOREIGN KEY (account_id) REFERENCES accounts(id)
);

-- Transactions & ledger
CREATE TABLE transactions (
    id                 UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    type               VARCHAR(16) NOT NULL CHECK (type IN ('PAYMENT', 'EXCHANGE', 'TRANSFER')),
    status             VARCHAR(16) NOT NULL CHECK (status IN ('PENDING', 'SUCCESS', 'FAILED')),
    initiator_user_id  UUID,
    merchant_id        BIGINT,
    description        TEXT,
    idempotency_key_id BIGINT,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at       TIMESTAMPTZ,
    CONSTRAINT fk_transactions_initiator FOREIGN KEY (initiator_user_id) REFERENCES users(id),
    CONSTRAINT fk_transactions_merchant FOREIGN KEY (merchant_id) REFERENCES merchants(id),
    CONSTRAINT fk_transactions_idemp FOREIGN KEY (idempotency_key_id) REFERENCES idempotency_keys(id)
);

CREATE TABLE transaction_entries (
    id              BIGSERIAL PRIMARY KEY,
    transaction_id  UUID        NOT NULL,
    account_id      UUID        NOT NULL,
    direction       VARCHAR(8)  NOT NULL CHECK (direction IN ('DEBIT', 'CREDIT')),
    amount          NUMERIC(26,6) NOT NULL,
    fee_component   BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_entries_transaction FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
    CONSTRAINT fk_entries_account FOREIGN KEY (account_id) REFERENCES accounts(id),
    CONSTRAINT chk_entries_amount_positive CHECK (amount > 0)
);

CREATE INDEX idx_entries_transaction ON transaction_entries (transaction_id);
CREATE INDEX idx_entries_account ON transaction_entries (account_id);

-- Exchange rates
CREATE TABLE exchange_rates (
    id             BIGSERIAL PRIMARY KEY,
    base_curr_id   BIGINT NOT NULL,
    target_curr_id BIGINT NOT NULL,
    rate           NUMERIC(18,8) NOT NULL,
    source         VARCHAR(64),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_exchange_base FOREIGN KEY (base_curr_id) REFERENCES currencies(id),
    CONSTRAINT fk_exchange_target FOREIGN KEY (target_curr_id) REFERENCES currencies(id),
    CONSTRAINT chk_exchange_positive CHECK (rate > 0),
    CONSTRAINT uq_exchange_pair UNIQUE (base_curr_id, target_curr_id)
);

-- Audit log
CREATE TABLE audit_logs (
    id          BIGSERIAL PRIMARY KEY,
    user_id     UUID,
    action      VARCHAR(64) NOT NULL,
    ip_address  INET,
    user_agent  VARCHAR(256),
    timestamp   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    extra_json  JSONB,
    CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Seed initial currencies
INSERT INTO currencies (code, symbol, precision)
VALUES ('RUB', '₽', 2),
       ('USD', '$', 2),
       ('EUR', '€', 2)
ON CONFLICT (code) DO NOTHING;

