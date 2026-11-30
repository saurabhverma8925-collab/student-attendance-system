package com.sas;

import com.sas.util.DBConnection;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * Integration test for simultaneous attendance submissions.
 *
 * <p>Review 1 asked for proof that two students — or a double-tapped button —
 * cannot create the same attendance record twice. The uniqueness rule lives in
 * the schema ({@code uq_attendance (student_id, subject_id, date)}), not in
 * application code, so the only honest way to test it is to hit a real
 * database at the same instant.</p>
 *
 * <p>N threads each open their own connection and insert the same
 * (student, subject, date) triple. Exactly one insert may commit; every other
 * thread must receive an {@link SQLException} from the database. The row count
 * for the triple is asserted to be 1 afterwards, so a silent duplicate write
 * fails the test as loudly as an accepted duplicate.</p>
 *
 * <p>Runs only against a live MySQL instance (it is an integration test, not a
 * unit test), and is therefore opt-in:</p>
 *
 * <pre>
 *   mvn test -Dsas.it=true
 *   # or with explicit credentials:
 *   mvn test -Dsas.it=true -DDB_URL="jdbc:mysql://localhost:3306/sas" -DDB_USER=root -DDB_PASSWORD=secret
 * </pre>
 *
 * <p>Without {@code -Dsas.it=true} the class is skipped, so a normal
 * {@code mvn test} on a machine with no database stays green.</p>
 */
@DisplayName("Attendance — simultaneous submissions hit the unique constraint")
@EnabledIfSystemProperty(named = "sas.it", matches = "true")
class AttendanceConcurrencyTest {

    /** Number of threads racing for the same record. */
    private static final int THREADS = 24;

    /** A date no seed data uses, so the test owns the triple outright. */
    private static final LocalDate CLASS_DATE = LocalDate.of(2099, 1, 15);

    private long studentId;
    private long subjectId;

    @BeforeEach
    void resolveFixture() throws SQLException {
        // Reuse the first seeded student and subject so the foreign keys hold.
        try (Connection c = DBConnection.getConnection();
             Statement st = c.createStatement()) {

            try (ResultSet rs = st.executeQuery("SELECT id FROM students ORDER BY id LIMIT 1")) {
                rs.next();
                studentId = rs.getLong(1);
            }
            try (ResultSet rs = st.executeQuery("SELECT id FROM subjects ORDER BY id LIMIT 1")) {
                rs.next();
                subjectId = rs.getLong(1);
            }
        }
        deleteTargetRows();
    }

    @AfterEach
    void cleanUp() throws SQLException {
        deleteTargetRows();
    }

    @Test
    @DisplayName("24 simultaneous inserts of the same student+subject+date store exactly one row")
    void simultaneousInserts_storeExactlyOneRow() throws Exception {
        ExecutorService pool = Executors.newFixedThreadPool(THREADS);
        CountDownLatch startLine = new CountDownLatch(1);
        CountDownLatch ready = new CountDownLatch(THREADS);
        AtomicInteger committed = new AtomicInteger();
        AtomicInteger rejected = new AtomicInteger();
        List<Future<?>> futures = new ArrayList<>();

        for (int i = 0; i < THREADS; i++) {
            final int threadNo = i + 1;
            futures.add(pool.submit(() -> {
                ready.countDown();
                try {
                    startLine.await();                       // all threads fire together
                    insertOnce(threadNo);
                    committed.incrementAndGet();
                } catch (SQLException e) {
                    rejected.incrementAndGet();              // duplicate key — the expected path
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                }
                return null;
            }));
        }

        ready.await(10, TimeUnit.SECONDS);
        startLine.countDown();                                // release the race
        for (Future<?> f : futures) {
            f.get(30, TimeUnit.SECONDS);
        }
        pool.shutdown();
        pool.awaitTermination(10, TimeUnit.SECONDS);

        assertEquals(1, committed.get(),
                "exactly one submission may commit");
        assertEquals(THREADS - 1, rejected.get(),
                "every other submission must be rejected by the database");
        assertEquals(1, countTargetRows(),
                "the table must hold exactly one row for the triple");
    }

    private void insertOnce(int threadNo) throws SQLException {
        String sql = "INSERT INTO attendance (student_id, subject_id, date, status, marked_by, marked_via) "
                + "VALUES (?, ?, ?, ?, ?, ?)";
        try (Connection c = DBConnection.getConnection();
             PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setLong(1, studentId);
            ps.setLong(2, subjectId);
            ps.setDate(3, Date.valueOf(CLASS_DATE));
            ps.setString(4, threadNo % 2 == 0 ? "Present" : "Absent");
            ps.setString(5, "thread-" + threadNo);
            ps.setString(6, "manual");
            ps.executeUpdate();
        }
    }

    private int countTargetRows() throws SQLException {
        String sql = "SELECT COUNT(*) FROM attendance WHERE student_id = ? AND subject_id = ? AND date = ?";
        try (Connection c = DBConnection.getConnection();
             PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setLong(1, studentId);
            ps.setLong(2, subjectId);
            ps.setDate(3, Date.valueOf(CLASS_DATE));
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return rs.getInt(1);
            }
        }
    }

    private void deleteTargetRows() throws SQLException {
        String sql = "DELETE FROM attendance WHERE student_id = ? AND subject_id = ? AND date = ?";
        try (Connection c = DBConnection.getConnection();
             PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setLong(1, studentId);
            ps.setLong(2, subjectId);
            ps.setDate(3, Date.valueOf(CLASS_DATE));
            ps.executeUpdate();
        }
    }
}
