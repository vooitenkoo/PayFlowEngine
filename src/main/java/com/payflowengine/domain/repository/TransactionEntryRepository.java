package com.payflowengine.domain.repository;

import com.payflowengine.domain.model.TransactionEntry;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TransactionEntryRepository extends JpaRepository<TransactionEntry, Long> {

    List<TransactionEntry> findByTransactionId(UUID transactionId);
}

