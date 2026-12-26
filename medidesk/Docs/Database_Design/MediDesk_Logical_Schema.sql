-- ============================================================
-- MEDIDESK HOSPITAL MANAGEMENT SYSTEM
-- Logical MySQL schema
-- Target: MySQL 8.0.16+ (CHECK constraints are enforced)
-- Engine: InnoDB | Charset: utf8mb4
--
-- IMPORTANT:
-- 1. Run this script once against a fresh schema.
-- 2. This script does NOT drop existing databases or tables.
-- 3. Actual medical files are stored outside MySQL. Only metadata
--    and relative storage paths are stored here.
-- 4. Application-level validation is still required for rules
--    that cannot be safely expressed as ordinary foreign keys.
-- ============================================================

CREATE DATABASE IF NOT EXISTS medidesk
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE medidesk;

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- ============================================================
-- 1. AUTHENTICATION, USERS, IDENTIFIERS AND PROFILES
-- ============================================================

CREATE TABLE users (
    id BIGINT NOT NULL AUTO_INCREMENT,
    role ENUM('ADMIN','DOCTOR','RECEPTIONIST','PATIENT','ACCOUNTANT') NOT NULL,
    login_identifier VARCHAR(50) NOT NULL,
    password_hash VARCHAR(255) NULL,
    account_status ENUM('PENDING_ACTIVATION','ACTIVE','DEACTIVATED')
        NOT NULL DEFAULT 'PENDING_ACTIVATION',
    failed_login_attempts INT NOT NULL DEFAULT 0,
    locked_until DATETIME NULL,
    last_login_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_users_login_identifier UNIQUE (login_identifier),
    CONSTRAINT chk_users_failed_attempts CHECK (failed_login_attempts >= 0),
    INDEX idx_users_role_status (role, account_status),
    INDEX idx_users_locked_until (locked_until)
) ENGINE=InnoDB;

CREATE TABLE identifier_sequences (
    id BIGINT NOT NULL AUTO_INCREMENT,
    identifier_type ENUM('PATIENT','DOCTOR','EMPLOYEE','ADMIN') NOT NULL,
    last_number BIGINT UNSIGNED NOT NULL DEFAULT 0,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_identifier_sequences_type UNIQUE (identifier_type)
) ENGINE=InnoDB;

CREATE TABLE otp_verifications (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    otp_hash VARCHAR(255) NOT NULL,
    purpose ENUM('ACCOUNT_ACTIVATION','PASSWORD_RESET') NOT NULL,
    expires_at DATETIME NOT NULL,
    verified_at DATETIME NULL,
    incorrect_attempts INT NOT NULL DEFAULT 0,
    invalidated_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_otp_verifications_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_otp_incorrect_attempts CHECK (incorrect_attempts >= 0),
    INDEX idx_otp_user_purpose_created (user_id, purpose, created_at),
    INDEX idx_otp_expiry (expires_at)
) ENGINE=InnoDB;

CREATE TABLE patients (
    id BIGINT NOT NULL AUTO_INCREMENT,
    patient_identifier VARCHAR(30) NOT NULL,
    user_id BIGINT NULL,
    full_name VARCHAR(150) NOT NULL,
    date_of_birth DATE NOT NULL,
    gender ENUM('MALE','FEMALE','OTHER','PREFER_NOT_TO_SAY') NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(254) NULL,
    address TEXT NOT NULL,
    emergency_contact_name VARCHAR(150) NOT NULL,
    emergency_contact_phone VARCHAR(20) NOT NULL,
    blood_group ENUM('A_POSITIVE','A_NEGATIVE','B_POSITIVE','B_NEGATIVE',
                     'AB_POSITIVE','AB_NEGATIVE','O_POSITIVE','O_NEGATIVE') NULL,
    patient_status ENUM('ACTIVE','INACTIVE') NOT NULL DEFAULT 'ACTIVE',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_patients_identifier UNIQUE (patient_identifier),
    CONSTRAINT uq_patients_user UNIQUE (user_id),
    CONSTRAINT uq_patients_phone UNIQUE (phone),
    CONSTRAINT fk_patients_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_patients_name (full_name),
    INDEX idx_patients_status (patient_status)
) ENGINE=InnoDB;

CREATE TABLE doctors (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_identifier VARCHAR(30) NOT NULL,
    user_id BIGINT NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    specialization VARCHAR(120) NOT NULL,
    qualification VARCHAR(255) NOT NULL,
    experience_years DECIMAL(4,1) NOT NULL DEFAULT 0,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(254) NOT NULL,
    address TEXT NULL,
    profile_photo_path VARCHAR(500) NULL,
    consultation_fee DECIMAL(12,2) NOT NULL,
    appointment_duration_minutes INT NOT NULL,
    doctor_status ENUM('ACTIVE','INACTIVE') NOT NULL DEFAULT 'ACTIVE',
    phone_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_doctors_identifier UNIQUE (doctor_identifier),
    CONSTRAINT uq_doctors_user UNIQUE (user_id),
    CONSTRAINT uq_doctors_phone UNIQUE (phone),
    CONSTRAINT fk_doctors_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_doctors_experience CHECK (experience_years >= 0),
    CONSTRAINT chk_doctors_fee CHECK (consultation_fee >= 0),
    CONSTRAINT chk_doctors_duration CHECK (appointment_duration_minutes > 0),
    INDEX idx_doctors_status_specialization (doctor_status, specialization)
) ENGINE=InnoDB;

CREATE TABLE staff_profiles (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    staff_identifier VARCHAR(30) NOT NULL,
    staff_type ENUM('ADMIN','RECEPTIONIST','ACCOUNTANT') NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(254) NULL,
    address TEXT NULL,
    phone_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_staff_user UNIQUE (user_id),
    CONSTRAINT uq_staff_identifier UNIQUE (staff_identifier),
    CONSTRAINT uq_staff_phone UNIQUE (phone),
    CONSTRAINT fk_staff_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_staff_type (staff_type)
) ENGINE=InnoDB;

-- ============================================================
-- 2. DEPARTMENTS AND DOCTOR MANAGEMENT
-- ============================================================

CREATE TABLE departments (
    id BIGINT NOT NULL AUTO_INCREMENT,
    department_name VARCHAR(120) NOT NULL,
    description TEXT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_departments_name UNIQUE (department_name)
) ENGINE=InnoDB;

CREATE TABLE doctor_departments (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    department_id BIGINT NOT NULL,
    assigned_by_user_id BIGINT NOT NULL,
    assigned_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at DATETIME NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_doctor_departments_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_doctor_departments_department
        FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_doctor_departments_assigned_by
        FOREIGN KEY (assigned_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_doctor_departments_doctor (doctor_id),
    INDEX idx_doctor_departments_department (department_id)
) ENGINE=InnoDB;

CREATE TABLE doctor_regular_schedules (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    day_of_week TINYINT UNSIGNED NOT NULL COMMENT '1=Monday ... 7=Sunday',
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    effective_from DATE NOT NULL,
    effective_to DATE NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_doctor_regular_schedules_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT chk_schedule_day CHECK (day_of_week BETWEEN 1 AND 7),
    CONSTRAINT chk_schedule_time CHECK (end_time > start_time),
    CONSTRAINT chk_schedule_dates CHECK (effective_to IS NULL OR effective_to >= effective_from),
    INDEX idx_doctor_schedule_lookup (doctor_id, day_of_week, is_active)
) ENGINE=InnoDB;

CREATE TABLE doctor_exceptional_availability (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    entered_by_user_id BIGINT NOT NULL,
    confirmed_by_user_id BIGINT NULL,
    status ENUM('PENDING_CONFIRMATION','CONFIRMED','REJECTED','CANCELLED')
        NOT NULL DEFAULT 'PENDING_CONFIRMATION',
    entered_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    confirmed_at DATETIME NULL,
    notes TEXT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_exceptional_availability_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_exceptional_availability_entered_by
        FOREIGN KEY (entered_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_exceptional_availability_confirmed_by
        FOREIGN KEY (confirmed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_exceptional_availability_time CHECK (end_at > start_at),
    INDEX idx_exceptional_availability_doctor_time (doctor_id, start_at, end_at, status)
) ENGINE=InnoDB;

CREATE TABLE doctor_leave_requests (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    leave_type ENUM('NORMAL','EMERGENCY') NOT NULL DEFAULT 'NORMAL',
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    reason TEXT NOT NULL,
    status ENUM('PENDING','APPROVED','REJECTED','CANCELLED')
        NOT NULL DEFAULT 'PENDING',
    submitted_by_user_id BIGINT NOT NULL,
    reviewed_by_user_id BIGINT NULL,
    reviewed_at DATETIME NULL,
    decision_reason TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_doctor_leave_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_doctor_leave_submitted_by
        FOREIGN KEY (submitted_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_doctor_leave_reviewed_by
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_doctor_leave_dates CHECK (end_at > start_at),
    INDEX idx_doctor_leave_period_status (doctor_id, status, start_at, end_at)
) ENGINE=InnoDB;

CREATE TABLE doctor_leave_cancellation_requests (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_leave_request_id BIGINT NOT NULL,
    requested_by_user_id BIGINT NOT NULL,
    request_reason TEXT NOT NULL,
    status ENUM('PENDING','APPROVED','REJECTED') NOT NULL DEFAULT 'PENDING',
    reviewed_by_user_id BIGINT NULL,
    reviewed_at DATETIME NULL,
    decision_reason TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_leave_cancel_leave
        FOREIGN KEY (doctor_leave_request_id) REFERENCES doctor_leave_requests(id) ON DELETE RESTRICT,
    CONSTRAINT fk_leave_cancel_requester
        FOREIGN KEY (requested_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_leave_cancel_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_leave_cancel_status (status, created_at)
) ENGINE=InnoDB;

CREATE TABLE doctor_appointment_duration_requests (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    requested_duration_minutes INT NOT NULL,
    request_reason TEXT NULL,
    status ENUM('PENDING','APPROVED','REJECTED') NOT NULL DEFAULT 'PENDING',
    reviewed_by_user_id BIGINT NULL,
    reviewed_at DATETIME NULL,
    decision_reason TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_duration_request_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_duration_request_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_requested_duration CHECK (requested_duration_minutes > 0),
    INDEX idx_duration_request_status (status, created_at)
) ENGINE=InnoDB;

-- ============================================================
-- 3. APPOINTMENT MANAGEMENT
-- ============================================================

CREATE TABLE appointments (
    id BIGINT NOT NULL AUTO_INCREMENT,
    appointment_reference VARCHAR(40) NOT NULL,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    department_id BIGINT NULL,
    requested_by_user_id BIGINT NOT NULL,
    requested_start_at DATETIME NOT NULL,
    requested_duration_minutes INT NOT NULL,
    scheduled_start_at DATETIME NULL,
    scheduled_end_at DATETIME NULL,
    appointment_duration_minutes INT NULL,
    status ENUM(
        'REQUESTED','UNDER_REVIEW','AWAITING_PATIENT_CONFIRMATION',
        'CONFIRMED','CHECKED_IN','IN_CONSULTATION','COMPLETED',
        'CANCELLED','REJECTED','NO_SHOW','RESCHEDULE_REQUESTED',
        'RESTORATION_REQUESTED','EXPIRED'
    ) NOT NULL DEFAULT 'REQUESTED',
    patient_notes TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_appointments_reference UNIQUE (appointment_reference),
    CONSTRAINT fk_appointments_patient
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE RESTRICT,
    CONSTRAINT fk_appointments_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_appointments_department
        FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_appointments_requested_by
        FOREIGN KEY (requested_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_requested_appointment_duration CHECK (requested_duration_minutes > 0),
    CONSTRAINT chk_scheduled_appointment_times CHECK (
        (scheduled_start_at IS NULL AND scheduled_end_at IS NULL)
        OR
        (scheduled_start_at IS NOT NULL AND scheduled_end_at IS NOT NULL
         AND scheduled_end_at > scheduled_start_at)
    ),
    CONSTRAINT chk_appointment_duration CHECK (
        appointment_duration_minutes IS NULL OR appointment_duration_minutes > 0
    ),
    INDEX idx_appointments_doctor_date_status (doctor_id, scheduled_start_at, status),
    INDEX idx_appointments_patient_date (patient_id, scheduled_start_at),
    INDEX idx_appointments_status_date (status, scheduled_start_at),
    INDEX idx_appointments_requested_date (requested_start_at)
) ENGINE=InnoDB;

CREATE TABLE appointment_status_history (
    id BIGINT NOT NULL AUTO_INCREMENT,
    appointment_id BIGINT NOT NULL,
    previous_status VARCHAR(50) NULL,
    new_status VARCHAR(50) NOT NULL,
    changed_by_user_id BIGINT NULL,
    actor_role ENUM('ADMIN','DOCTOR','RECEPTIONIST','PATIENT','ACCOUNTANT','SYSTEM') NOT NULL,
    change_source ENUM('USER','SYSTEM') NOT NULL DEFAULT 'USER',
    reason TEXT NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_appointment_status_history_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_appointment_status_history_user
        FOREIGN KEY (changed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_appointment_status_history_time (appointment_id, changed_at)
) ENGINE=InnoDB;

CREATE TABLE appointment_cancellation_history (
    id BIGINT NOT NULL AUTO_INCREMENT,
    appointment_id BIGINT NOT NULL,
    cancelled_by_user_id BIGINT NOT NULL,
    actor_role ENUM('ADMIN','DOCTOR','RECEPTIONIST','PATIENT','ACCOUNTANT') NOT NULL,
    cancellation_reason TEXT NOT NULL,
    cancelled_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    slot_released BOOLEAN NOT NULL DEFAULT TRUE,
    notification_outcome VARCHAR(100) NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_appointment_cancellation_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_appointment_cancellation_user
        FOREIGN KEY (cancelled_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_appointment_cancellation_time (appointment_id, cancelled_at)
) ENGINE=InnoDB;

CREATE TABLE appointment_restoration_requests (
    id BIGINT NOT NULL AUTO_INCREMENT,
    appointment_id BIGINT NOT NULL,
    request_number INT UNSIGNED NOT NULL,
    requested_by_user_id BIGINT NOT NULL,
    request_reason TEXT NULL,
    request_status ENUM(
        'SUBMITTED','UNDER_REVIEW','AWAITING_PATIENT_CONFIRMATION',
        'APPROVED','REJECTED','EXPIRED'
    ) NOT NULL DEFAULT 'SUBMITTED',
    reviewed_by_user_id BIGINT NULL,
    reviewer_reason TEXT NULL,
    requested_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_at DATETIME NULL,
    expires_at DATETIME NULL,
    resolved_at DATETIME NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_restoration_appointment_request_number
        UNIQUE (appointment_id, request_number),
    CONSTRAINT fk_restoration_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_restoration_requester
        FOREIGN KEY (requested_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_restoration_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_restoration_request_number CHECK (request_number > 0),
    INDEX idx_restoration_status_expiry (request_status, expires_at),
    INDEX idx_restoration_appointment_status (appointment_id, request_status)
) ENGINE=InnoDB;

CREATE TABLE appointment_alternative_proposals (
    id BIGINT NOT NULL AUTO_INCREMENT,
    appointment_id BIGINT NOT NULL,
    restoration_request_id BIGINT NULL,
    proposal_type ENUM('INITIAL_BOOKING','RESCHEDULE','RESTORATION','DOCTOR_UNAVAILABILITY') NOT NULL,
    proposed_start_at DATETIME NOT NULL,
    proposed_end_at DATETIME NOT NULL,
    proposed_by_user_id BIGINT NOT NULL,
    response_status ENUM('PENDING','ACCEPTED','DECLINED','EXPIRED') NOT NULL DEFAULT 'PENDING',
    response_due_at DATETIME NOT NULL,
    responded_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_alternative_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_alternative_restoration
        FOREIGN KEY (restoration_request_id) REFERENCES appointment_restoration_requests(id) ON DELETE RESTRICT,
    CONSTRAINT fk_alternative_proposed_by
        FOREIGN KEY (proposed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_alternative_time CHECK (proposed_end_at > proposed_start_at),
    INDEX idx_alternative_appointment_status (appointment_id, response_status),
    INDEX idx_alternative_response_due (response_status, response_due_at)
) ENGINE=InnoDB;

CREATE TABLE appointment_reminders (
    id BIGINT NOT NULL AUTO_INCREMENT,
    appointment_id BIGINT NOT NULL,
    notification_id BIGINT NULL,
    scheduled_at DATETIME NOT NULL,
    reminder_interval_minutes INT NOT NULL,
    recipient_user_id BIGINT NOT NULL,
    channel ENUM('SMS','EMAIL') NOT NULL,
    status ENUM('SCHEDULED','SENT','FAILED','CANCELLED') NOT NULL DEFAULT 'SCHEDULED',
    attempt_count INT NOT NULL DEFAULT 0,
    last_failure_reason TEXT NULL,
    sent_at DATETIME NULL,
    cancelled_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_appointment_reminder_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_appointment_reminder_recipient
        FOREIGN KEY (recipient_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_reminder_interval CHECK (reminder_interval_minutes > 0),
    CONSTRAINT chk_reminder_attempt_count CHECK (attempt_count >= 0),
    INDEX idx_appointment_reminder_due (status, scheduled_at),
    INDEX idx_appointment_reminder_appointment (appointment_id, status)
) ENGINE=InnoDB;

-- ============================================================
-- 4. MEDICAL RECORDS: CATEGORIES, DOCUMENTS AND VERSIONS
-- ============================================================

CREATE TABLE medical_record_categories (
    id BIGINT NOT NULL AUTO_INCREMENT,
    category_name VARCHAR(100) NOT NULL,
    description VARCHAR(500) NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_medical_record_category_name UNIQUE (category_name)
) ENGINE=InnoDB;

CREATE TABLE medical_document_series (
    id BIGINT NOT NULL AUTO_INCREMENT,
    patient_id BIGINT NOT NULL,
    current_document_id BIGINT NULL,
    record_status ENUM('ACTIVE','ARCHIVED','ENTERED_IN_ERROR') NOT NULL DEFAULT 'ACTIVE',
    lifecycle_reason TEXT NULL,
    last_meaningful_change_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    archived_at DATETIME NULL,
    lifecycle_updated_by_user_id BIGINT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_document_series_patient
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE RESTRICT,
    CONSTRAINT fk_document_series_lifecycle_user
        FOREIGN KEY (lifecycle_updated_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_document_series_patient_status (patient_id, record_status),
    INDEX idx_document_series_archive_due (record_status, last_meaningful_change_at)
) ENGINE=InnoDB;

CREATE TABLE medical_documents (
    id BIGINT NOT NULL AUTO_INCREMENT,
    document_series_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    version_number INT UNSIGNED NOT NULL DEFAULT 1,
    corrected_from_document_id BIGINT NULL,
    category_id BIGINT NOT NULL,
    title VARCHAR(200) NOT NULL,
    report_date DATE NULL,
    hospital_lab_name VARCHAR(200) NULL,
    description TEXT NULL,
    original_file_name VARCHAR(255) NOT NULL,
    storage_path VARCHAR(1000) NOT NULL,
    file_size_bytes BIGINT UNSIGNED NOT NULL,
    mime_type VARCHAR(100) NOT NULL,
    file_checksum CHAR(64) NOT NULL,
    uploaded_by_user_id BIGINT NOT NULL,
    uploaded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    source_type ENUM('PATIENT_UPLOAD','RECEPTIONIST_UPLOAD','DOCTOR_CREATED') NOT NULL,
    verification_status ENUM('PENDING_REVIEW','VERIFIED','REJECTED','NOT_REQUIRED')
        NOT NULL DEFAULT 'PENDING_REVIEW',
    assigned_doctor_id BIGINT NULL,
    verification_due_at DATETIME NULL,
    overdue_notification_sent_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_medical_document_series_version
        UNIQUE (document_series_id, version_number),
    CONSTRAINT fk_medical_document_series
        FOREIGN KEY (document_series_id) REFERENCES medical_document_series(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_document_patient
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_document_corrected_from
        FOREIGN KEY (corrected_from_document_id) REFERENCES medical_documents(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_document_category
        FOREIGN KEY (category_id) REFERENCES medical_record_categories(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_document_uploader
        FOREIGN KEY (uploaded_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_document_assigned_doctor
        FOREIGN KEY (assigned_doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT chk_medical_document_version CHECK (version_number > 0),
    CONSTRAINT chk_medical_document_size CHECK (file_size_bytes > 0),
    INDEX idx_medical_documents_series (document_series_id, version_number),
    INDEX idx_medical_documents_category (category_id),
    INDEX idx_medical_documents_report_date (report_date),
    INDEX idx_medical_documents_uploaded_at (uploaded_at),
    INDEX idx_medical_documents_verification (verification_status),
    INDEX idx_medical_documents_patient_verification (patient_id, verification_status),
    INDEX idx_medical_documents_patient_category_date (patient_id, category_id, report_date),
    INDEX idx_medical_documents_patient_checksum (patient_id, file_checksum),
    INDEX idx_medical_documents_assigned_due (assigned_doctor_id, verification_status, verification_due_at)
) ENGINE=InnoDB;

-- Circular current-version pointer is added after medical_documents exists.
ALTER TABLE medical_document_series
    ADD CONSTRAINT fk_document_series_current_document
    FOREIGN KEY (current_document_id) REFERENCES medical_documents(id) ON DELETE RESTRICT;

CREATE TABLE medical_document_verification_history (
    id BIGINT NOT NULL AUTO_INCREMENT,
    medical_document_id BIGINT NOT NULL,
    reviewed_by_user_id BIGINT NOT NULL,
    previous_status ENUM('PENDING_REVIEW','VERIFIED','REJECTED','NOT_REQUIRED') NULL,
    new_status ENUM('VERIFIED','REJECTED') NOT NULL,
    rejection_reason TEXT NULL,
    reviewed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_document_verification_document
        FOREIGN KEY (medical_document_id) REFERENCES medical_documents(id) ON DELETE RESTRICT,
    CONSTRAINT fk_document_verification_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_document_rejection_reason CHECK (
        new_status <> 'REJECTED' OR rejection_reason IS NOT NULL
    ),
    INDEX idx_document_verification_history (medical_document_id, reviewed_at)
) ENGINE=InnoDB;

-- ============================================================
-- 5. MEDICAL RECORDS: CLINICAL RECORDS AND VISIT CONTENT
-- ============================================================

CREATE TABLE clinical_records (
    id BIGINT NOT NULL AUTO_INCREMENT,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    appointment_id BIGINT NULL,
    current_version_id BIGINT NULL,
    record_status ENUM('ACTIVE','ARCHIVED','ENTERED_IN_ERROR') NOT NULL DEFAULT 'ACTIVE',
    lifecycle_reason TEXT NULL,
    last_meaningful_change_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    archived_at DATETIME NULL,
    lifecycle_updated_by_user_id BIGINT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_clinical_record_patient
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE RESTRICT,
    CONSTRAINT fk_clinical_record_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_clinical_record_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_clinical_record_lifecycle_user
        FOREIGN KEY (lifecycle_updated_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT uq_clinical_record_appointment UNIQUE (appointment_id),
    INDEX idx_clinical_records_patient (patient_id, record_status),
    INDEX idx_clinical_records_doctor (doctor_id, created_at),
    INDEX idx_clinical_records_archive_due (record_status, last_meaningful_change_at)
) ENGINE=InnoDB;

CREATE TABLE clinical_record_versions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    clinical_record_id BIGINT NOT NULL,
    version_number INT UNSIGNED NOT NULL,
    visit_date DATETIME NOT NULL,
    observations TEXT NULL,
    diagnosis_summary TEXT NULL,
    clinical_notes LONGTEXT NULL,
    follow_up_notes TEXT NULL,
    patient_instructions TEXT NULL,
    change_reason TEXT NULL,
    created_by_user_id BIGINT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_clinical_record_version UNIQUE (clinical_record_id, version_number),
    CONSTRAINT fk_clinical_record_version_record
        FOREIGN KEY (clinical_record_id) REFERENCES clinical_records(id) ON DELETE RESTRICT,
    CONSTRAINT fk_clinical_record_version_creator
        FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_clinical_record_version_number CHECK (version_number > 0),
    INDEX idx_clinical_record_versions_visit_date (visit_date)
) ENGINE=InnoDB;

ALTER TABLE clinical_records
    ADD CONSTRAINT fk_clinical_record_current_version
    FOREIGN KEY (current_version_id) REFERENCES clinical_record_versions(id) ON DELETE RESTRICT;

CREATE TABLE clinical_record_diagnoses (
    id BIGINT NOT NULL AUTO_INCREMENT,
    clinical_record_version_id BIGINT NOT NULL,
    diagnosis_name VARCHAR(255) NOT NULL,
    diagnosis_description TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_clinical_diagnosis_version
        FOREIGN KEY (clinical_record_version_id) REFERENCES clinical_record_versions(id) ON DELETE RESTRICT,
    INDEX idx_clinical_diagnosis_name (diagnosis_name)
) ENGINE=InnoDB;

CREATE TABLE prescriptions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    clinical_record_version_id BIGINT NOT NULL,
    prescription_date DATE NOT NULL,
    instructions TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_prescription_clinical_version
        FOREIGN KEY (clinical_record_version_id) REFERENCES clinical_record_versions(id) ON DELETE RESTRICT,
    INDEX idx_prescriptions_version (clinical_record_version_id)
) ENGINE=InnoDB;

CREATE TABLE prescription_items (
    id BIGINT NOT NULL AUTO_INCREMENT,
    prescription_id BIGINT NOT NULL,
    medicine_name VARCHAR(255) NOT NULL,
    dosage VARCHAR(120) NULL,
    frequency VARCHAR(120) NULL,
    duration VARCHAR(120) NULL,
    route VARCHAR(100) NULL,
    special_instructions TEXT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_prescription_item_prescription
        FOREIGN KEY (prescription_id) REFERENCES prescriptions(id) ON DELETE RESTRICT,
    INDEX idx_prescription_items_prescription (prescription_id)
) ENGINE=InnoDB;

CREATE TABLE medical_test_orders (
    id BIGINT NOT NULL AUTO_INCREMENT,
    clinical_record_version_id BIGINT NOT NULL,
    test_name VARCHAR(255) NOT NULL,
    test_category VARCHAR(120) NULL,
    instructions TEXT NULL,
    recommended_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status ENUM('RECOMMENDED','ORDERED','COMPLETED','CANCELLED') NOT NULL DEFAULT 'RECOMMENDED',
    PRIMARY KEY (id),
    CONSTRAINT fk_medical_test_order_version
        FOREIGN KEY (clinical_record_version_id) REFERENCES clinical_record_versions(id) ON DELETE RESTRICT,
    INDEX idx_medical_test_orders_version (clinical_record_version_id, recommended_at)
) ENGINE=InnoDB;

CREATE TABLE medical_test_results (
    id BIGINT NOT NULL AUTO_INCREMENT,
    medical_test_order_id BIGINT NULL,
    clinical_record_version_id BIGINT NOT NULL,
    result_summary TEXT NULL,
    result_details LONGTEXT NULL,
    result_date DATE NULL,
    recorded_by_user_id BIGINT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_medical_test_result_order
        FOREIGN KEY (medical_test_order_id) REFERENCES medical_test_orders(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_test_result_version
        FOREIGN KEY (clinical_record_version_id) REFERENCES clinical_record_versions(id) ON DELETE RESTRICT,
    CONSTRAINT fk_medical_test_result_recorder
        FOREIGN KEY (recorded_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_medical_test_results_order (medical_test_order_id),
    INDEX idx_medical_test_results_version (clinical_record_version_id)
) ENGINE=InnoDB;

CREATE TABLE medical_record_correction_requests (
    id BIGINT NOT NULL AUTO_INCREMENT,
    medical_document_id BIGINT NULL,
    clinical_record_id BIGINT NULL,
    requested_by_user_id BIGINT NOT NULL,
    reviewed_by_user_id BIGINT NULL,
    resubmitted_from_request_id BIGINT NULL,
    correction_reason TEXT NOT NULL,
    proposed_changes JSON NOT NULL,
    reviewer_decision_reason TEXT NULL,
    request_status ENUM('SUBMITTED','UNDER_REVIEW','APPROVED','REJECTED')
        NOT NULL DEFAULT 'SUBMITTED',
    requested_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_at DATETIME NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_correction_document
        FOREIGN KEY (medical_document_id) REFERENCES medical_documents(id) ON DELETE RESTRICT,
    CONSTRAINT fk_correction_clinical_record
        FOREIGN KEY (clinical_record_id) REFERENCES clinical_records(id) ON DELETE RESTRICT,
    CONSTRAINT fk_correction_requester
        FOREIGN KEY (requested_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_correction_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_correction_resubmitted_from
        FOREIGN KEY (resubmitted_from_request_id) REFERENCES medical_record_correction_requests(id) ON DELETE RESTRICT,
    CONSTRAINT chk_correction_exactly_one_target CHECK (
        (medical_document_id IS NOT NULL AND clinical_record_id IS NULL)
        OR
        (medical_document_id IS NULL AND clinical_record_id IS NOT NULL)
    ),
    CONSTRAINT chk_correction_rejection_reason CHECK (
        request_status <> 'REJECTED' OR reviewer_decision_reason IS NOT NULL
    ),
    INDEX idx_correction_status_requested (request_status, requested_at)
) ENGINE=InnoDB;

-- ============================================================
-- 6. MEDICAL RECORD SHARING AND DOCTOR ACCESS
-- ============================================================

CREATE TABLE external_shares (
    id BIGINT NOT NULL AUTO_INCREMENT,
    share_reference VARCHAR(60) NOT NULL,
    link_token_hash VARCHAR(255) NOT NULL,
    initiated_by_user_id BIGINT NOT NULL,
    processed_by_user_id BIGINT NULL,
    recipient_name VARCHAR(150) NOT NULL,
    recipient_email VARCHAR(254) NULL,
    recipient_phone VARCHAR(20) NULL,
    organization_name VARCHAR(200) NULL,
    professional_role VARCHAR(120) NULL,
    sharing_basis ENUM('PATIENT_AUTHORIZATION','TREATMENT_BASIS','AUTHORIZED_EXCEPTION')
        NOT NULL,
    sharing_reason TEXT NOT NULL,
    permission_level ENUM('VIEW_ONLY','VIEW_DOWNLOAD','VIEW_DOWNLOAD_PRINT') NOT NULL,
    expires_at DATETIME NOT NULL,
    share_status ENUM('ACTIVE','EXPIRED','REVOKED') NOT NULL DEFAULT 'ACTIVE',
    blocked_until DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    revoked_at DATETIME NULL,
    revoked_by_user_id BIGINT NULL,
    revocation_reason TEXT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_external_share_reference UNIQUE (share_reference),
    CONSTRAINT uq_external_share_token_hash UNIQUE (link_token_hash),
    CONSTRAINT fk_external_share_initiator
        FOREIGN KEY (initiated_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_external_share_processor
        FOREIGN KEY (processed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_external_share_revoker
        FOREIGN KEY (revoked_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_external_share_recipient_channel CHECK (
        recipient_email IS NOT NULL OR recipient_phone IS NOT NULL
    ),
    INDEX idx_external_shares_status_expiry (share_status, expires_at)
) ENGINE=InnoDB;

CREATE TABLE external_share_documents (
    id BIGINT NOT NULL AUTO_INCREMENT,
    external_share_id BIGINT NOT NULL,
    shared_version_id BIGINT NOT NULL,
    added_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_external_share_document_version UNIQUE (external_share_id, shared_version_id),
    CONSTRAINT fk_external_share_document_share
        FOREIGN KEY (external_share_id) REFERENCES external_shares(id) ON DELETE RESTRICT,
    CONSTRAINT fk_external_share_document_version
        FOREIGN KEY (shared_version_id) REFERENCES medical_documents(id) ON DELETE RESTRICT,
    INDEX idx_external_share_documents_version (shared_version_id)
) ENGINE=InnoDB;

CREATE TABLE external_share_otp_challenges (
    id BIGINT NOT NULL AUTO_INCREMENT,
    external_share_id BIGINT NOT NULL,
    otp_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    incorrect_attempts INT NOT NULL DEFAULT 0,
    verified_at DATETIME NULL,
    invalidated_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_external_share_otp_share
        FOREIGN KEY (external_share_id) REFERENCES external_shares(id) ON DELETE RESTRICT,
    CONSTRAINT chk_external_share_otp_attempts CHECK (incorrect_attempts >= 0),
    INDEX idx_external_share_otp_expiry (external_share_id, expires_at)
) ENGINE=InnoDB;

CREATE TABLE external_share_sessions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    external_share_id BIGINT NOT NULL,
    session_token_hash VARCHAR(255) NOT NULL,
    started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_activity_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at DATETIME NOT NULL,
    terminated_at DATETIME NULL,
    termination_reason ENUM('LOGOUT','INACTIVITY','LINK_EXPIRED','LINK_REVOKED') NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_external_share_session_token UNIQUE (session_token_hash),
    CONSTRAINT fk_external_share_session_share
        FOREIGN KEY (external_share_id) REFERENCES external_shares(id) ON DELETE RESTRICT,
    INDEX idx_external_share_session_expiry (external_share_id, expires_at)
) ENGINE=InnoDB;

CREATE TABLE doctor_patient_care_relationships (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    relationship_status ENUM('ACTIVE','TERMINATED','TRANSFERRED') NOT NULL DEFAULT 'ACTIVE',
    started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at DATETIME NULL,
    ended_by_user_id BIGINT NULL,
    termination_reason TEXT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_care_relationship_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_care_relationship_patient
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE RESTRICT,
    CONSTRAINT fk_care_relationship_ended_by
        FOREIGN KEY (ended_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_care_relationship_patient_status (patient_id, relationship_status),
    INDEX idx_care_relationship_doctor_status (doctor_id, relationship_status)
) ENGINE=InnoDB;

CREATE TABLE doctor_emergency_access_sessions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    doctor_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    initial_justification TEXT NOT NULL,
    started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at DATETIME NOT NULL,
    terminated_at DATETIME NULL,
    termination_reason ENUM('MANUAL','EXPIRED','ADMIN_REVOKED') NULL,
    session_status ENUM('ACTIVE','EXPIRED','TERMINATED') NOT NULL DEFAULT 'ACTIVE',
    admin_review_status ENUM('PENDING','REVIEWED') NOT NULL DEFAULT 'PENDING',
    reviewed_by_user_id BIGINT NULL,
    reviewed_at DATETIME NULL,
    admin_review_notes TEXT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_emergency_access_doctor
        FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE RESTRICT,
    CONSTRAINT fk_emergency_access_patient
        FOREIGN KEY (patient_id) REFERENCES patients(id) ON DELETE RESTRICT,
    CONSTRAINT fk_emergency_access_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_emergency_access_status_expiry (session_status, expires_at),
    INDEX idx_emergency_access_patient (patient_id, started_at)
) ENGINE=InnoDB;

CREATE TABLE doctor_emergency_access_history (
    id BIGINT NOT NULL AUTO_INCREMENT,
    emergency_access_session_id BIGINT NOT NULL,
    action_type ENUM('EXTENDED','MANUALLY_TERMINATED','ADMIN_REVOKED','ADMIN_REVIEWED') NOT NULL,
    performed_by_user_id BIGINT NOT NULL,
    justification TEXT NULL,
    previous_expiry_at DATETIME NULL,
    new_expiry_at DATETIME NULL,
    action_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_emergency_access_history_session
        FOREIGN KEY (emergency_access_session_id) REFERENCES doctor_emergency_access_sessions(id) ON DELETE RESTRICT,
    CONSTRAINT fk_emergency_access_history_actor
        FOREIGN KEY (performed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_emergency_access_history_session (emergency_access_session_id, action_at)
) ENGINE=InnoDB;

-- ============================================================
-- 7. BILLING, PAYMENTS AND REFUNDS
-- ============================================================

CREATE TABLE bills (
    id BIGINT NOT NULL AUTO_INCREMENT,
    bill_reference VARCHAR(50) NOT NULL,
    appointment_id BIGINT NOT NULL,
    generated_by_user_id BIGINT NOT NULL,
    total_amount DECIMAL(12,2) NOT NULL,
    payment_status ENUM('PAID','UNPAID','PARTIALLY_PAID','FAILED')
        NOT NULL DEFAULT 'UNPAID',
    generated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_bills_reference UNIQUE (bill_reference),
    CONSTRAINT uq_bills_appointment UNIQUE (appointment_id),
    CONSTRAINT fk_bills_appointment
        FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_bills_generated_by
        FOREIGN KEY (generated_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_bill_total CHECK (total_amount >= 0),
    INDEX idx_bills_payment_status (payment_status, generated_at)
) ENGINE=InnoDB;

CREATE TABLE payments (
    id BIGINT NOT NULL AUTO_INCREMENT,
    bill_id BIGINT NOT NULL,
    payment_reference VARCHAR(80) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    payment_method ENUM('CASH','UPI','DEBIT_CARD','CREDIT_CARD') NOT NULL,
    payment_channel ENUM('OFFLINE','ONLINE') NOT NULL,
    payment_status ENUM('PENDING','PAID','FAILED','REFUNDED','PARTIALLY_REFUNDED')
        NOT NULL DEFAULT 'PENDING',
    recorded_by_user_id BIGINT NULL,
    gateway_reference VARCHAR(255) NULL,
    failure_reason TEXT NULL,
    paid_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_payments_reference UNIQUE (payment_reference),
    CONSTRAINT fk_payments_bill
        FOREIGN KEY (bill_id) REFERENCES bills(id) ON DELETE RESTRICT,
    CONSTRAINT fk_payments_recorder
        FOREIGN KEY (recorded_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    INDEX idx_payments_bill_status (bill_id, payment_status),
    INDEX idx_payments_paid_at (paid_at)
) ENGINE=InnoDB;

CREATE TABLE refund_requests (
    id BIGINT NOT NULL AUTO_INCREMENT,
    payment_id BIGINT NOT NULL,
    requested_by_user_id BIGINT NOT NULL,
    requested_amount DECIMAL(12,2) NOT NULL,
    request_reason TEXT NOT NULL,
    request_status ENUM('PENDING','APPROVED','REJECTED','PROCESSING','PROCESSED','FAILED')
        NOT NULL DEFAULT 'PENDING',
    reviewed_by_user_id BIGINT NULL,
    reviewer_reason TEXT NULL,
    requested_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_at DATETIME NULL,
    processed_at DATETIME NULL,
    processing_reference VARCHAR(255) NULL,
    failure_reason TEXT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_refund_payment
        FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE RESTRICT,
    CONSTRAINT fk_refund_requester
        FOREIGN KEY (requested_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_refund_reviewer
        FOREIGN KEY (reviewed_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_refund_amount CHECK (requested_amount > 0),
    INDEX idx_refund_status_requested (request_status, requested_at),
    INDEX idx_refund_payment (payment_id, request_status)
) ENGINE=InnoDB;

-- ============================================================
-- 8. SHARED NOTIFICATIONS AND USER PREFERENCES
-- ============================================================

CREATE TABLE notifications (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    event_type VARCHAR(100) NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    reference_type VARCHAR(80) NULL,
    reference_id BIGINT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    read_at DATETIME NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_notifications_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_notifications_user_read_created (user_id, is_read, created_at),
    INDEX idx_notifications_reference (reference_type, reference_id)
) ENGINE=InnoDB;

CREATE TABLE notification_deliveries (
    id BIGINT NOT NULL AUTO_INCREMENT,
    notification_id BIGINT NOT NULL,
    channel ENUM('IN_APP','EMAIL','SMS') NOT NULL,
    attempt_number INT UNSIGNED NOT NULL DEFAULT 1,
    delivery_status ENUM('PENDING','SENT','FAILED') NOT NULL DEFAULT 'PENDING',
    attempted_at DATETIME NULL,
    delivered_at DATETIME NULL,
    failure_reason TEXT NULL,
    provider_reference VARCHAR(255) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_notification_delivery_notification
        FOREIGN KEY (notification_id) REFERENCES notifications(id) ON DELETE RESTRICT,
    CONSTRAINT chk_notification_attempt CHECK (attempt_number > 0),
    INDEX idx_notification_delivery_status (delivery_status, created_at),
    INDEX idx_notification_delivery_notification (notification_id, channel, attempt_number)
) ENGINE=InnoDB;

CREATE TABLE user_notification_preferences (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    channel ENUM('EMAIL','SMS') NOT NULL,
    event_category VARCHAR(100) NOT NULL,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_user_notification_preference
        UNIQUE (user_id, channel, event_category),
    CONSTRAINT fk_user_notification_preference_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Appointment reminders now link to the shared notification table.
ALTER TABLE appointment_reminders
    ADD CONSTRAINT fk_appointment_reminder_notification
    FOREIGN KEY (notification_id) REFERENCES notifications(id) ON DELETE RESTRICT;

-- ============================================================
-- 9. CENTRAL AUDIT LOGS AND SYSTEM CONFIGURATION
-- ============================================================

CREATE TABLE audit_logs (
    id BIGINT NOT NULL AUTO_INCREMENT,
    actor_user_id BIGINT NULL,
    actor_role ENUM('ADMIN','DOCTOR','RECEPTIONIST','PATIENT','ACCOUNTANT','SYSTEM') NOT NULL,
    action_type VARCHAR(120) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id BIGINT NULL,
    reason TEXT NULL,
    details JSON NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_audit_logs_actor
        FOREIGN KEY (actor_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    INDEX idx_audit_actor_time (actor_user_id, created_at),
    INDEX idx_audit_entity (entity_type, entity_id, created_at),
    INDEX idx_audit_action_time (action_type, created_at)
) ENGINE=InnoDB;

CREATE TABLE system_settings (
    id BIGINT NOT NULL AUTO_INCREMENT,
    setting_key VARCHAR(150) NOT NULL,
    setting_value LONGTEXT NOT NULL,
    value_type ENUM('STRING','INTEGER','DECIMAL','BOOLEAN','JSON') NOT NULL,
    description VARCHAR(500) NULL,
    updated_by_user_id BIGINT NOT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT uq_system_settings_key UNIQUE (setting_key),
    CONSTRAINT fk_system_settings_updated_by
        FOREIGN KEY (updated_by_user_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 10. INITIAL REFERENCE DATA
-- ============================================================

INSERT INTO identifier_sequences (identifier_type, last_number)
VALUES
    ('PATIENT', 0),
    ('DOCTOR', 0),
    ('EMPLOYEE', 0),
    ('ADMIN', 0);

INSERT INTO medical_record_categories (category_name, description)
VALUES
    ('Blood Reports', 'Blood test and hematology reports'),
    ('Radiology Reports', 'X-ray, CT, MRI, ultrasound and related reports'),
    ('Pathology Reports', 'Pathology and tissue examination reports'),
    ('Diagnostic Reports', 'Other diagnostic investigation reports'),
    ('Prescriptions', 'Prescription documents uploaded as external records'),
    ('Clinical Records', 'Clinical documents and visit-related records'),
    ('Other Documents', 'Other relevant medical documents');

-- ============================================================
-- 11. POST-CREATION DESIGN NOTES
-- ============================================================
-- The following rules must also be implemented in the Spring
-- Boot Service layer (ordinary FKs/CHECK constraints alone do
-- not fully enforce them):
--
-- A. USERS / PROFILES
--    * users.role must match the associated profile type.
--    * patients.user_id is optional; doctors.user_id is mandatory.
--    * staff_profiles.user_id is mandatory and one-to-one.
--    * users.login_identifier must match the profile's business ID.
--    * Patient phone uniqueness is enforced within patients;
--      staff phone uniqueness is enforced within staff_profiles.
--    * Business IDs are generated under a transaction with a
--      row lock on identifier_sequences.
--
-- B. APPOINTMENTS
--    * Prevent overlapping confirmed bookings for the same doctor.
--      Use a transaction and suitable locking/availability strategy.
--    * Validate regular schedules, confirmed exceptional availability,
--      approved leave, doctor active status and requested duration.
--    * Only one pending restoration request per appointment.
--    * Revalidate a slot before accepting an alternative or restoration.
--    * Do not silently alter or cancel existing appointments when
--      a doctor's schedule, leave or active status changes.
--
-- C. MEDICAL RECORDS
--    * medical_document_series.current_document_id must point to a
--      document belonging to that same series.
--    * clinical_records.current_version_id must point to a version
--      belonging to that same clinical record.
--    * A new series/record is created first, its first version is
--      inserted, then the current pointer is updated in one transaction.
--    * Patient-uploaded and Receptionist-uploaded external reports
--      start PENDING_REVIEW; Doctor-created clinical records use
--      NOT_REQUIRED for external-document verification.
--    * A rejected document requires a rejection reason.
--    * A corrected resubmission is a new document linked through
--      corrected_from_document_id; it starts PENDING_REVIEW.
--    * Duplicate detection is scoped to the same patient using
--      patient_id + file_checksum. The patient scope is obtained
--      through medical_document_series.
--    * A medical_test_result's order, when supplied, must belong to
--      the same clinical_record_version as the result.
--    * Correction requests must target exactly one of a medical
--      document or a clinical record. Rejection reason is mandatory.
--    * Only verified external documents can be shared.
--    * A shared document row points to the exact document version.
--    * Archive/entered-in-error lifecycle is applied at document-series
--      level and clinical-record level respectively.
--
-- D. BILLING
--    * bills.total_amount is a snapshot of the applicable consultation fee.
--    * Recalculate bill payment status from successful payment totals
--      and outstanding amount; failed attempts do not erase payments.
--    * Validate that cumulative successful payments do not exceed
--      the bill balance unless an explicitly approved policy permits it.
--    * Validate refund totals against refundable successful payments.
--    * Online gateway operations are external side effects and are
--      not rolled back by a MySQL transaction.
--
-- E. NOTIFICATIONS / AUDIT
--    * In-app notifications are always enabled.
--    * Retry important notification deliveries according to settings.
--    * Audit logs are append-only in application authorization rules.
--    * Polymorphic audit entity references intentionally do not use
--      a foreign key to every business table.
--
-- F. SECURITY / FILES
--    * Store password, OTP, external link and session tokens as hashes.
--    * Validate actual uploaded file content, not only client MIME type.
--    * Store actual files outside MySQL; storage_path is relative to
--      a configurable storage root.
--    * Never expose storage_path as a public URL.
--
-- G. TRANSACTIONS
--    * Use Service-layer transactions where multiple related database
--      changes must succeed or fail together.
--    * Do not add unnecessary transactions around one independent
--      database operation. File storage, SMS/email and payment gateway
--      actions require separate failure/compensation handling.
--
-- END OF MEDIDESK LOGICAL SCHEMA
-- ============================================================
