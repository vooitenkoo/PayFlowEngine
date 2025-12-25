package com.payflowengine.domain.repository;

import com.payflowengine.domain.model.ExchangeRate;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ExchangeRateRepository extends JpaRepository<ExchangeRate, Long> {

    Optional<ExchangeRate> findTopByBaseCurrencyCodeAndTargetCurrencyCodeOrderByUpdatedAtDesc(
            String baseCurrencyCode, String targetCurrencyCode);
}

