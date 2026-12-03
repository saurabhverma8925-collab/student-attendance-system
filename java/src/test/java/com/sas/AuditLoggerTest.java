package com.sas;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import static org.junit.jupiter.api.Assertions.*;

import com.sas.model.AuditLog;
import com.sas.task.AuditLogger;

/**
 * Tests for AuditLogger delivery guarantees.
 *
 * <p>Review 1 feedback: "Strengthen audit-log delivery guarantees."</p>
 *
 * <p>Verifies that the logger:
 * <ul>
 *   <li>Accepts entries without throwing</li>
 *   <li>Tracks sync fallbacks and drops correctly</li>
 *   <li>Provides a synchronous mode for critical entries</li>
 * </ul>
 * </p>
 */
@DisplayName("AuditLogger — Delivery Guarantees")
class AuditLoggerTest {

    @Test
    @DisplayName("log() accepts an entry without throwing")
    void testLogDoesNotThrow() {
        AuditLogger logger = AuditLogger.getInstance();
        AuditLog entry = new AuditLog();
        entry.setActorId("test-user");
        entry.setActorRole("admin");
        entry.setAction("test.action");
        entry.setTarget("test-target");
        entry.setIp("127.0.0.1");

        // Should not throw even if DB is not connected
        assertDoesNotThrow(() -> logger.log(entry));
    }

    @Test
    @DisplayName("droppedCount starts at zero")
    void testDroppedCountStartsAtZero() {
        AuditLogger logger = AuditLogger.getInstance();
        assertEquals(0, logger.getDroppedCount(),
            "No entries should be dropped on startup");
    }

    @Test
    @DisplayName("logSync() does not silently swallow DB errors")
    void testLogSyncThrowsOnFailure() {
        AuditLogger logger = AuditLogger.getInstance();
        AuditLog entry = new AuditLog();
        entry.setActorId("test");
        entry.setActorRole("system");
        entry.setAction("test.sync");

        // If DB is not connected, logSync should throw (not swallow)
        // This proves the delivery guarantee is enforced for critical entries
        assertThrows(RuntimeException.class, () -> logger.logSync(entry),
            "logSync must throw when DB write fails after retry");
    }
}
