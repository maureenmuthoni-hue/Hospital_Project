-- PART 1: Staging
-- 1. Appointments Enriched Includes: AppointmentID, PatientID, DoctorID, AppointmentDate,
-- Status (normalized), patient first/last, doctor first/last, specialization, plus a pure date column 
-- extracted from AppointmentDate.

CREATE OR REPLACE VIEW Appointments_Enriched AS
SELECT
    a.appointment_id,
    a.patient_id,
    a.doctor_id,
    a.appointment_date,
    DATE(a.appointment_date) AS AppointmentDateOnly,
    INITCAP(a.status) AS Status,
    
    p.first_name AS PatientFirstName,
    p.last_name AS PatientLastName,
    
    d.first_name AS DoctorFirstName,
    d.last_name AS DoctorLastName,
    d.specialization
FROM
    appointments a
JOIN
    patients p ON a.patient_id = p.patient_id
JOIN
    doctors d ON a.doctor_id = d.doctor_id;

-- 2. Patient Balances Aggregates per PatientID: Total Billed, Total Paid,
-- Total Outstanding (from Admissions ↔ Bills).

CREATE OR REPLACE VIEW Patient_Balances AS
SELECT
    a.patient_id,
    SUM(b.total_amount) AS TotalBilled,
    SUM(b.paid_amount) AS TotalPaid,
    SUM(b.outstanding_amount) AS TotalOutstanding
FROM
    admissions a
JOIN
    bills b ON a.admission_id = b.admission_id
GROUP BY
    a.patient_id;

    
-- 3. Doctor Monthly Metrics Per month & DoctorID: total appointments,
-- cancelled appointments, cancellation rate.

set search_path to hospital;
CREATE VIEW Doctor_Monthly_Metrics AS
SELECT
    a.doctor_id,
    TO_CHAR(a.appointment_date::date, 'YYYY-MM') AS AppointmentMonth,
    COUNT(a.appointment_id) AS TotalAppointments,
    SUM(CASE WHEN a.status = 'Cancelled' THEN 1 ELSE 0 END) AS CancelledAppointments,
    (
        SUM(CASE WHEN a.status = 'Cancelled' THEN 1 ELSE 0 END)::NUMERIC /
        COUNT(a.appointment_id)::NUMERIC
    ) * 100 AS CancellationRate
FROM
    appointments a
GROUP BY
    a.doctor_id,
    TO_CHAR(a.appointment_date::date, 'YYYY-MM');