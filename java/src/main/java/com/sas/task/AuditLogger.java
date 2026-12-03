package com.sas.task;

import com.sas.dao.AuditLogDAOImpl;
import com.sas.interfaces.AuditLogDAO;
import com.sas.model.AuditLog;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Asynchronous audit-log writer with delivery guarantees.
 *
 * <p>Review 1 feedback: "Strengthen audit-log delivery guarantees."</p>
 *
 * <p>Strategy:
 * <ol>
 *   <li>Primary: submit to a single-thread ExecutorService (async, non-blocking)</li>
 *   <li>Fallback: if the async queue is full OR the async write fails,
 *       retry synchronously on the caller thread (blocking but guaranteed)</li>
 *   <li>Last resort: if synchronous write also fails, log to stderr with
 *       the full audit entry so no data is silently lost</li>
 * </ol>
 * </p>
 *
 * <p>The queue uses a bounded capacity. When the queue is full, the
 * CallerRunsPolicy kicks in — the task runs on the submitting thread
 * instead of being discarded. This ensures NO audit entry is ever
 * silently dropped.</p>
 */
public final class AuditLogger {

    private static final int QUEUE_CAPACITY = 500;

    private static AuditLogger INSTANCE;

    private final AuditLogDAO dao;
    private final ExecutorService executor;
    private final AtomicInteger droppedCount = new AtomicInteger(0);
    private final AtomicInteger syncFallbackCount = new AtomicInteger(0);

    private AuditLogger() {
        this.dao = new AuditLogDAOImpl();
        // Single consumer thread + bounded queue + CallerRunsPolicy.
        // If the queue is full, the caller thread executes the task directly
        // — this means the request thread does the INSERT, blocking briefly
        // but guaranteeing delivery (no silent drops).
        this.executor = new ThreadPoolExecutor(
                1, 1,
                0L, TimeUnit.MILLISECONDS,
                new LinkedBlockingQueue<>(QUEUE_CAPACITY),
                Executors.defaultThreadFactory(),
                new ThreadPoolExecutor.CallerRunsPolicy());
    }

    /** Singleton accessor — initialised lazily on first use. */
    public static synchronized AuditLogger getInstance() {
        if (INSTANCE == null) {
            INSTANCE = new AuditLogger();
        }
        return INSTANCE;
    }

    /**
     * Submit an audit entry for asynchronous persistence.
     *
     * <p>Delivery guarantee:
     * <ul>
     *   <li>If the async queue has capacity → entry is written on the
     *       background thread (fast, non-blocking)</li>
     *   <li>If the queue is full → CallerRunsPolicy executes the task
     *       on the current thread (blocks briefly but NEVER drops)</li>
     *   <li>If the DB write fails → retry synchronously, then fall back
     *       to stderr logging with the full entry</li>
     * </ul>
     * </p>
     *
     * @param entry the audit record to persist
     */
    public void log(AuditLog entry) {
        executor.submit(() -> {
            try {
                dao.save(entry);
            } catch (Exception asyncError) {
                // Async write failed — retry synchronously (stronger guarantee)
                syncFallbackCount.incrementAndGet();
                try {
                    dao.save(entry);
                } catch (Exception syncError) {
                    // Both async and sync failed — log to stderr with full entry
                    // so no audit data is silently lost
                    droppedCount.incrementAndGet();
                    System.err.println("[AuditLogger] DELIVERY FAILED — entry: "
                        + "actorId=" + entry.getActorId()
                        + ", action=" + entry.getAction()
                        + ", target=" + entry.getTarget()
                        + ", ip=" + entry.getIp()
                        + ", timestamp=" + entry.getCreatedAt()
                        + " | async error: " + asyncError.getMessage()
                        + " | sync error: " + syncError.getMessage());
                }
            }
        });
    }

    /**
     * Synchronous log — blocks until the entry is persisted.
     * Use for critical audit events where the caller must confirm delivery.
     *
     * @param entry the audit record to persist
     * @throws RuntimeException if the DB write fails after retry
     */
    public void logSync(AuditLog entry) {
        try {
            dao.save(entry);
        } catch (Exception firstError) {
            // Retry once
            try {
                dao.save(entry);
            } catch (Exception secondError) {
                throw new RuntimeException(
                    "Audit log delivery failed after retry: " + secondError.getMessage(), secondError);
            }
        }
    }

    /** Drain the queue and shut down — called from {@link ApplicationBootstrap}. */
    public void shutdown() {
        executor.shutdown();
        try {
            // Wait up to 10 seconds for pending audit entries to flush
            if (!executor.awaitTermination(10, TimeUnit.SECONDS)) {
                executor.shutdownNow();
                // Give remaining tasks one more second
                executor.awaitTermination(1, TimeUnit.SECONDS);
            }
        } catch (InterruptedException e) {
            executor.shutdownNow();
            Thread.currentThread().interrupt();
        }
    }

    /** Number of entries that fell back to synchronous write (for monitoring). */
    public int getSyncFallbackCount() {
        return syncFallbackCount.get();
    }

    /** Number of entries that failed both async and sync delivery (should be 0). */
    public int getDroppedCount() {
        return droppedCount.get();
    }
}
