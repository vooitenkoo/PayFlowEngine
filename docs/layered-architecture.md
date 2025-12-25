# Слоистая архитектура PayFlowEngine

Архитектура делится на три вертикали (пользовательская, core-денежная и инженерная) и четыре технических слоя (Interfaces → Application → Domain → Infrastructure). Слои живут в одноимённых пакетах `com.payflowengine.*` и связаны только сверху вниз.

## 1. Пользователь и безопасность (Interfaces Layer)
- **API & DTOs (`interfaces.api`)** — REST-контроллеры, описывающие конечные точки регистрации, логина, работы с кошельками, профилем и KYC.
- **Auth & Security (`interfaces.security`)** — фильтры JWT (access + refresh), конфигурация Spring Security, rate limiting адаптер (Redis Lua/Leaky bucket), хранение и проверка idempotency-ключей.
- **User Profile (`application.profile`)** — оркестрация обновления профиля, запуск KYC-процессов через доменные сервисы.

## 2. Денежные операции (Application + Domain Layers)
- **Use-case сервисы (`application.payments`, `application.exchange`, `application.wallet`)** — атомарные фасады, которые проверяют ACL/балансы, координируют доменные сервисы и публикуют доменные события.
- **Domain модели (`domain.user`, `domain.account`, `domain.transaction`)** — агрегаты `User`, `Account`, `Transaction` удерживают бизнес-инварианты (овердрафт, комиссии, double-entry).
- **Политики комиссий и валют (`domain.pricing`, `domain.fx`)** — правило расчёта fee, курс обмена, лимиты.
- **Repositories (Ports)** — интерфейсы, за которыми скрываются адаптеры JPA/Flyway.

## 3. Инженерные фичи (Infrastructure Layer)
- **Persistence (`infrastructure.persistence`)** — реализации репозиториев на Spring Data JPA + Hibernate. Используют оптимистические блокировки и версионирование балансов.
- **Migrations (`src/main/resources/db/migration`)** — Flyway управляет схемой, начиная с `V1__init_payflow_schema.sql`.
- **Messaging (`infrastructure.messaging`)** — Kafka-паблишеры отправляют события об успешных транзакциях в топики `wallet.transactions`.
- **Caching & Rate limiting (`infrastructure.redis`)** — Redis хранит лимиты запросов и предвычисленные JWT-блэклисты.
- **Observability (`infrastructure.monitoring`)** — Spring Boot Actuator + аудит действий пользователей.

## Сквозные требования
- **Идемпотентность** — контроллеры принимают `Idempotency-Key`, `application` слой проверяет запись в таблице `idempotency_keys`, а `domain` слой убеждается, что повтор не создаёт дубликаты.
- **Double-entry ledger** — каждый `Transaction` порождает пары `TransactionEntry` (дебет/кредит). Инварианты проверяются в доменном сервисе.
- **Transactional boundary** — публичные методы application-слоя обёрнуты в `@Transactional`, что гарантирует атомарность P2P, обмена и оплаты мерчантов.
- **Расширяемость** — новые мерчанты и методы оплаты добавляются через конфигурацию без затрагивания доменных правил.

