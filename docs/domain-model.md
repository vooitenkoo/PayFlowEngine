# Доменные сущности

| Сущность | Поля | Описание |
| --- | --- | --- |
| **User** | `id (UUID)`, `email`, `password_hash`, `role (USER, ADMIN)`, `status (ACTIVE, BANNED)`, `created_at`, `updated_at` | Учётная запись и безопасность. |
| **Profile** | `user_id (FK)`, `first_name`, `last_name`, `phone`, `kyc_status (PENDING, VERIFIED, REJECTED)`, `birth_date`, `country` | 1:1 с User, хранит персональные данные для KYC. |
| **Currency** | `id`, `code (RUB, USD, EUR, ...)`, `symbol`, `precision` | Справочник валют, управляет количеством знаков после запятой. |
| **Account** | `id (UUID)`, `user_id (FK nullable для системных)`, `currency_id (FK)`, `balance`, `type (CLIENT, SYSTEM)`, `version` | Денежный счёт. `version` включен в Optimistic Lock. |
| **PaymentMethod** | `id`, `user_id (FK)`, `type (CARD, IBAN)`, `masked_number`, `meta_json`, `is_default` | Сохранённые реквизиты пользователя. |
| **Transaction** | `id (UUID)`, `type (PAYMENT, EXCHANGE, TRANSFER)`, `status (PENDING, SUCCESS, FAILED)`, `initiator_user_id`, `created_at`, `completed_at`, `description` | Шапка операции. |
| **TransactionEntry** | `id`, `transaction_id (FK)`, `account_id (FK)`, `amount`, `direction (DEBIT/CREDIT)`, `fee_component` | Проводки double-entry. |
| **ExchangeRate** | `id`, `base_curr_id`, `target_curr_id`, `rate`, `updated_at`, `source` | Курс конвертации, используется внутренним обменником. |
| **Merchant** | `id`, `name`, `account_id (FK)`, `category`, `is_active`, `metadata` | Получатели оплаты (Steam, МТС). |
| **AuditLog** | `id`, `user_id (FK)`, `action`, `ip_address`, `user_agent`, `timestamp`, `extra_json` | История действий. |
| **IdempotencyKey** | `id`, `key`, `request_hash`, `response_payload`, `expires_at`, `created_at`, `owner_user_id` | Гарантия защиты от повторных списаний. |

> Все суммы хранятся в `NUMERIC(26, 6)` и валидируются в доменном слое.

