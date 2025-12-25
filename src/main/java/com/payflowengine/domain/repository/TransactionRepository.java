package com.payflowengine.domain.repository;

import com.payflowengine.domain.model.Transaction;
import com.payflowengine.domain.model.enums.TransactionStatus;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TransactionRepository extends JpaRepository<Transaction, UUID> {

    List<Transaction> findByStatus(TransactionStatus status);
}

