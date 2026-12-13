-- ============================================================================
-- CINEFLOW — Complete MySQL 8.0+ Database Schema (UTC Baseline)
-- Stage 1: Foundation Reference DDL & Core RBAC / Settings Seeds
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `cineflow`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `cineflow`;

SET NAMES utf8mb4;
SET TIME_ZONE = '+00:00';
SET FOREIGN_KEY_CHECKS = 0;

-- ============================================================================
-- 1. CINEMA & BRANCHES (Defined early so users can FK to cinema_branches)
-- ============================================================================

CREATE TABLE IF NOT EXISTS `cinemas` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `code` VARCHAR(32) NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `tagline` VARCHAR(255) NULL DEFAULT NULL,
  `support_email` VARCHAR(150) NULL DEFAULT NULL,
  `support_phone` VARCHAR(40) NULL DEFAULT NULL,
  `logo_url` VARCHAR(500) NULL DEFAULT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cinemas_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `cinema_branches` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `cinema_id` BIGINT UNSIGNED NOT NULL,
  `code` VARCHAR(32) NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `city` VARCHAR(100) NOT NULL DEFAULT 'Phnom Penh',
  `address` VARCHAR(255) NOT NULL,
  `phone` VARCHAR(40) NULL DEFAULT NULL,
  `latitude` DECIMAL(10,7) NULL DEFAULT NULL,
  `longitude` DECIMAL(10,7) NULL DEFAULT NULL,
  `timezone` VARCHAR(64) NOT NULL DEFAULT 'Asia/Phnom_Penh',
  `opening_hours` JSON NULL DEFAULT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_cinema_branches_code` (`code`),
  KEY `idx_cinema_branches_cinema_active` (`cinema_id`, `is_active`),
  CONSTRAINT `fk_cinema_branches_cinema`
    FOREIGN KEY (`cinema_id`) REFERENCES `cinemas` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 2. IDENTITY & RBAC MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `users` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `uuid` CHAR(36) NOT NULL,
  `branch_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'Non-null for branch-scoped staff/admins',
  `full_name` VARCHAR(150) NOT NULL,
  `email` VARCHAR(191) NOT NULL,
  `phone` VARCHAR(32) NULL DEFAULT NULL,
  `password` VARCHAR(255) NOT NULL,
  `avatar_url` VARCHAR(500) NULL DEFAULT NULL,
  `language` VARCHAR(10) NOT NULL DEFAULT 'en',
  `status` ENUM('ACTIVE', 'SUSPENDED') NOT NULL DEFAULT 'ACTIVE',
  `email_verified_at` TIMESTAMP NULL DEFAULT NULL,
  `last_login_at` TIMESTAMP NULL DEFAULT NULL,
  `remember_token` VARCHAR(100) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_uuid` (`uuid`),
  UNIQUE KEY `uq_users_email` (`email`),
  UNIQUE KEY `uq_users_phone` (`phone`),
  KEY `idx_users_branch_status` (`branch_id`, `status`),
  CONSTRAINT `fk_users_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `roles` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `slug` VARCHAR(64) NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `description` VARCHAR(255) NULL DEFAULT NULL,
  `is_branch_only` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_slug` (`slug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `permissions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `slug` VARCHAR(100) NOT NULL,
  `module` VARCHAR(64) NOT NULL,
  `description` VARCHAR(255) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_permissions_slug` (`slug`),
  KEY `idx_permissions_module` (`module`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `role_user` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `role_id` BIGINT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_role_user_pair` (`user_id`, `role_id`),
  KEY `idx_role_user_role` (`role_id`),
  CONSTRAINT `fk_role_user_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_role_user_role`
    FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `permission_role` (
  `permission_id` BIGINT UNSIGNED NOT NULL,
  `role_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`permission_id`, `role_id`),
  KEY `idx_permission_role_role` (`role_id`),
  CONSTRAINT `fk_permission_role_permission`
    FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_permission_role_role`
    FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `personal_access_tokens` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `tokenable_type` VARCHAR(255) NOT NULL,
  `tokenable_id` BIGINT UNSIGNED NOT NULL,
  `name` VARCHAR(255) NOT NULL,
  `token` VARCHAR(64) NOT NULL,
  `abilities` TEXT NULL,
  `last_used_at` TIMESTAMP NULL DEFAULT NULL,
  `expires_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_personal_access_tokens_token` (`token`),
  KEY `idx_personal_access_tokens_tokenable` (`tokenable_type`, `tokenable_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `device_tokens` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `platform` ENUM('ANDROID', 'IOS', 'WEB') NOT NULL,
  `fcm_token` VARCHAR(512) NOT NULL,
  `token_hash` CHAR(64) NOT NULL,
  `device_name` VARCHAR(120) NULL DEFAULT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `last_seen_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_device_tokens_hash` (`token_hash`),
  KEY `idx_device_tokens_user_active` (`user_id`, `is_active`),
  CONSTRAINT `fk_device_tokens_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 3. THEATER & SEAT LAYOUT MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `theaters` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `branch_id` BIGINT UNSIGNED NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `screen_type` ENUM('2D', '3D', 'IMAX', 'VIP_HALL') NOT NULL DEFAULT '2D',
  `total_rows` SMALLINT UNSIGNED NOT NULL,
  `total_cols` SMALLINT UNSIGNED NOT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_theaters_branch_name` (`branch_id`, `name`),
  KEY `idx_theaters_branch_active` (`branch_id`, `is_active`),
  CONSTRAINT `fk_theaters_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `seats` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `theater_id` BIGINT UNSIGNED NOT NULL,
  `row_label` VARCHAR(8) NOT NULL,
  `seat_number` SMALLINT UNSIGNED NOT NULL,
  `seat_code` VARCHAR(16) NOT NULL COMMENT 'e.g. A1, D12',
  `row_index` SMALLINT UNSIGNED NOT NULL COMMENT '0-based visual Y coordinate',
  `col_index` SMALLINT UNSIGNED NOT NULL COMMENT '0-based visual X coordinate',
  `seat_type` ENUM('STANDARD', 'VIP', 'COUPLE') NOT NULL DEFAULT 'STANDARD',
  `price_multiplier` DECIMAL(5,2) NOT NULL DEFAULT 1.00,
  `extra_price_usd` DECIMAL(8,2) NOT NULL DEFAULT 0.00,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_seats_theater_code` (`theater_id`, `seat_code`),
  UNIQUE KEY `uq_seats_theater_grid` (`theater_id`, `row_index`, `col_index`),
  KEY `idx_seats_theater_active` (`theater_id`, `is_active`),
  CONSTRAINT `fk_seats_theater`
    FOREIGN KEY (`theater_id`) REFERENCES `theaters` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 4. MOVIE & GENRE MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `movies` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `slug` VARCHAR(191) NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `title_km` VARCHAR(200) NULL DEFAULT NULL,
  `description` TEXT NULL,
  `duration_minutes` SMALLINT UNSIGNED NOT NULL,
  `age_rating` ENUM('G', 'PG', 'PG-13', 'R', 'NC-17') NOT NULL DEFAULT 'PG-13',
  `language` VARCHAR(64) NOT NULL DEFAULT 'English',
  `subtitle` VARCHAR(64) NULL DEFAULT 'Khmer',
  `release_date` DATE NULL DEFAULT NULL,
  `poster_url` VARCHAR(500) NULL DEFAULT NULL,
  `backdrop_url` VARCHAR(500) NULL DEFAULT NULL,
  `trailer_url` VARCHAR(500) NULL DEFAULT NULL,
  `status` ENUM('COMING_SOON', 'NOW_SHOWING', 'ENDED') NOT NULL DEFAULT 'COMING_SOON',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_movies_slug` (`slug`),
  KEY `idx_movies_status_release` (`status`, `release_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `genres` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `slug` VARCHAR(100) NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `name_km` VARCHAR(100) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_genres_slug` (`slug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `movie_genres` (
  `movie_id` BIGINT UNSIGNED NOT NULL,
  `genre_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`movie_id`, `genre_id`),
  KEY `idx_movie_genres_genre` (`genre_id`),
  CONSTRAINT `fk_movie_genres_movie`
    FOREIGN KEY (`movie_id`) REFERENCES `movies` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_movie_genres_genre`
    FOREIGN KEY (`genre_id`) REFERENCES `genres` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 5. SCHEDULE MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `showtimes` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `movie_id` BIGINT UNSIGNED NOT NULL,
  `theater_id` BIGINT UNSIGNED NOT NULL,
  `branch_id` BIGINT UNSIGNED NOT NULL COMMENT 'Branch reference for fast branch isolation',
  `starts_at` DATETIME NOT NULL COMMENT 'Stored in UTC',
  `ends_at` DATETIME NOT NULL COMMENT 'Stored in UTC',
  `base_price_usd` DECIMAL(10,2) NOT NULL,
  `status` ENUM('SCHEDULED', 'ON_SALE', 'CANCELLED', 'COMPLETED') NOT NULL DEFAULT 'ON_SALE',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_showtimes_movie_start` (`movie_id`, `starts_at`),
  KEY `idx_showtimes_branch_start` (`branch_id`, `starts_at`),
  KEY `idx_showtimes_theater_window` (`theater_id`, `starts_at`, `ends_at`),
  CONSTRAINT `fk_showtimes_movie`
    FOREIGN KEY (`movie_id`) REFERENCES `movies` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_showtimes_theater`
    FOREIGN KEY (`theater_id`) REFERENCES `theaters` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_showtimes_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `showtime_seats` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `showtime_id` BIGINT UNSIGNED NOT NULL,
  `seat_id` BIGINT UNSIGNED NOT NULL,
  `seat_type` ENUM('STANDARD', 'VIP', 'COUPLE') NOT NULL,
  `price_usd` DECIMAL(10,2) NOT NULL,
  `status` ENUM('AVAILABLE', 'HELD', 'BOOKED', 'BLOCKED') NOT NULL DEFAULT 'AVAILABLE',
  `held_by` BIGINT UNSIGNED NULL DEFAULT NULL,
  `held_until` DATETIME NULL DEFAULT NULL COMMENT 'UTC hold expiration mirror for fast availability inspection',
  `blocked_reason` VARCHAR(255) NULL DEFAULT NULL,
  `version` INT UNSIGNED NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_showtime_seats_showtime_seat` (`showtime_id`, `seat_id`),
  KEY `idx_showtime_seats_status` (`showtime_id`, `status`),
  KEY `idx_showtime_seats_held_until` (`status`, `held_until`),
  CONSTRAINT `fk_showtime_seats_showtime`
    FOREIGN KEY (`showtime_id`) REFERENCES `showtimes` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_showtime_seats_seat`
    FOREIGN KEY (`seat_id`) REFERENCES `seats` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_showtime_seats_user`
    FOREIGN KEY (`held_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 6. PROMOTIONS (Defined before bookings so bookings can FK to promotion_id)
-- ============================================================================

CREATE TABLE IF NOT EXISTS `promotions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `code` VARCHAR(40) NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `description` VARCHAR(255) NULL DEFAULT NULL,
  `discount_type` ENUM('PERCENTAGE', 'FIXED_USD') NOT NULL,
  `discount_value` DECIMAL(10,2) NOT NULL,
  `min_order_usd` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `max_discount_usd` DECIMAL(10,2) NULL DEFAULT NULL,
  `usage_limit` INT UNSIGNED NULL DEFAULT NULL,
  `limit_per_user` INT UNSIGNED NOT NULL DEFAULT 1,
  `used_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `starts_at` DATETIME NOT NULL,
  `ends_at` DATETIME NOT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_promotions_code` (`code`),
  KEY `idx_promotions_active_window` (`is_active`, `starts_at`, `ends_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 7. BOOKING & SEAT HOLD MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `seat_holds` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `uuid` CHAR(36) NOT NULL,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `showtime_id` BIGINT UNSIGNED NOT NULL,
  `seat_ids` JSON NOT NULL,
  `seat_count` TINYINT UNSIGNED NOT NULL,
  `status` ENUM('ACTIVE', 'CONVERTED', 'EXPIRED', 'RELEASED') NOT NULL DEFAULT 'ACTIVE',
  `expires_at` DATETIME NOT NULL COMMENT 'UTC timestamp (default +300s)',
  `released_at` DATETIME NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_seat_holds_uuid` (`uuid`),
  KEY `idx_seat_holds_status_expires` (`status`, `expires_at`),
  KEY `idx_seat_holds_user_showtime` (`user_id`, `showtime_id`, `status`),
  CONSTRAINT `fk_seat_holds_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_seat_holds_showtime`
    FOREIGN KEY (`showtime_id`) REFERENCES `showtimes` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `bookings` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `booking_code` VARCHAR(32) NOT NULL COMMENT 'e.g. CF-20261212-A1B2C3',
  `user_id` BIGINT UNSIGNED NOT NULL,
  `showtime_id` BIGINT UNSIGNED NOT NULL,
  `branch_id` BIGINT UNSIGNED NOT NULL,
  `seat_hold_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `promotion_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `seat_count` TINYINT UNSIGNED NOT NULL,
  `subtotal_usd` DECIMAL(10,2) NOT NULL,
  `discount_usd` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `total_usd` DECIMAL(10,2) NOT NULL,
  `status` ENUM('PENDING', 'CONFIRMED', 'CANCELLED', 'EXPIRED', 'REFUNDED') NOT NULL DEFAULT 'PENDING',
  `expires_at` DATETIME NULL DEFAULT NULL COMMENT 'UTC checkout expiration time',
  `confirmed_at` DATETIME NULL DEFAULT NULL,
  `cancelled_at` DATETIME NULL DEFAULT NULL,
  `cancel_reason` VARCHAR(255) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_bookings_code` (`booking_code`),
  KEY `idx_bookings_user_created` (`user_id`, `created_at`),
  KEY `idx_bookings_branch_status` (`branch_id`, `status`),
  KEY `idx_bookings_status_expires` (`status`, `expires_at`),
  CONSTRAINT `fk_bookings_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_bookings_showtime`
    FOREIGN KEY (`showtime_id`) REFERENCES `showtimes` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_bookings_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_bookings_seat_hold`
    FOREIGN KEY (`seat_hold_id`) REFERENCES `seat_holds` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_bookings_promotion`
    FOREIGN KEY (`promotion_id`) REFERENCES `promotions` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `booking_seats` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `booking_id` BIGINT UNSIGNED NOT NULL,
  `showtime_id` BIGINT UNSIGNED NOT NULL,
  `seat_id` BIGINT UNSIGNED NOT NULL,
  `seat_code` VARCHAR(16) NOT NULL,
  `seat_type` ENUM('STANDARD', 'VIP', 'COUPLE') NOT NULL,
  `price_usd` DECIMAL(10,2) NOT NULL,
  `status` ENUM('PENDING', 'CONFIRMED', 'CANCELLED', 'EXPIRED', 'REFUNDED') NOT NULL DEFAULT 'PENDING',
  `active_lock` TINYINT GENERATED ALWAYS AS (CASE WHEN `status` IN ('PENDING', 'CONFIRMED') THEN 1 ELSE NULL END) VIRTUAL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_booking_seats_active_lock` (`showtime_id`, `seat_id`, `active_lock`),
  UNIQUE KEY `uq_booking_seats_booking_seat` (`booking_id`, `seat_id`),
  KEY `idx_booking_seats_showtime` (`showtime_id`),
  CONSTRAINT `fk_booking_seats_booking`
    FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_booking_seats_showtime`
    FOREIGN KEY (`showtime_id`) REFERENCES `showtimes` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_booking_seats_seat`
    FOREIGN KEY (`seat_id`) REFERENCES `seats` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `promotion_usages` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `promotion_id` BIGINT UNSIGNED NOT NULL,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `booking_id` BIGINT UNSIGNED NOT NULL,
  `discount_usd` DECIMAL(10,2) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_promotion_usages_booking` (`booking_id`),
  KEY `idx_promotion_usages_promo_user` (`promotion_id`, `user_id`),
  CONSTRAINT `fk_promotion_usages_promotion`
    FOREIGN KEY (`promotion_id`) REFERENCES `promotions` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_promotion_usages_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_promotion_usages_booking`
    FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 8. PAYMENT MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `payments` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `uuid` CHAR(36) NOT NULL,
  `booking_id` BIGINT UNSIGNED NOT NULL,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `branch_id` BIGINT UNSIGNED NOT NULL,
  `provider` ENUM('BAKONG_KHQR', 'SANDBOX') NOT NULL,
  `currency` ENUM('USD', 'KHR') NOT NULL DEFAULT 'USD',
  `amount` DECIMAL(12,2) NOT NULL,
  `exchange_rate` DECIMAL(10,2) NOT NULL DEFAULT 4100.00,
  `amount_usd` DECIMAL(10,2) NOT NULL,
  `request_key` VARCHAR(100) NOT NULL,
  `transaction_ref` VARCHAR(128) NULL DEFAULT NULL,
  `khqr_payload` TEXT NULL,
  `khqr_md5` VARCHAR(64) NULL DEFAULT NULL,
  `status` ENUM('INITIATED', 'PENDING', 'PAID', 'FAILED', 'EXPIRED', 'CANCELLED', 'REFUNDED') NOT NULL DEFAULT 'INITIATED',
  `expires_at` DATETIME NULL DEFAULT NULL,
  `paid_at` DATETIME NULL DEFAULT NULL,
  `refunded_at` DATETIME NULL DEFAULT NULL,
  `refund_reason` VARCHAR(255) NULL DEFAULT NULL,
  `metadata` JSON NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_payments_uuid` (`uuid`),
  UNIQUE KEY `uq_payments_idempotency` (`request_key`),
  UNIQUE KEY `uq_payments_provider_ref` (`provider`, `transaction_ref`),
  KEY `idx_payments_booking_status` (`booking_id`, `status`),
  KEY `idx_payments_khqr_md5` (`khqr_md5`),
  KEY `idx_payments_branch_status_paid` (`branch_id`, `status`, `paid_at`),
  CONSTRAINT `fk_payments_booking`
    FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_payments_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_payments_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `payment_webhooks` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `payment_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `provider` VARCHAR(32) NOT NULL,
  `event_id` VARCHAR(128) NULL DEFAULT NULL,
  `payload_hash` CHAR(64) NOT NULL,
  `is_verified` TINYINT(1) NOT NULL DEFAULT 0,
  `status` ENUM('RECEIVED', 'PROCESSED', 'IGNORED_DUPLICATE', 'FAILED') NOT NULL DEFAULT 'RECEIVED',
  `error_message` VARCHAR(255) NULL DEFAULT NULL,
  `payload` JSON NOT NULL,
  `headers` JSON NULL DEFAULT NULL,
  `processed_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_payment_webhooks_provider_event` (`provider`, `event_id`),
  KEY `idx_payment_webhooks_hash` (`payload_hash`),
  KEY `idx_payment_webhooks_payment` (`payment_id`),
  CONSTRAINT `fk_payment_webhooks_payment`
    FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 9. TICKET & QR CHECK-IN MODULE
-- ============================================================================

CREATE TABLE IF NOT EXISTS `tickets` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `ticket_code` VARCHAR(32) NOT NULL COMMENT 'Human-readable code e.g. TKT-9F4K2M',
  `booking_id` BIGINT UNSIGNED NOT NULL,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `showtime_id` BIGINT UNSIGNED NOT NULL,
  `branch_id` BIGINT UNSIGNED NOT NULL,
  `qr_hash` CHAR(64) NOT NULL COMMENT 'SHA-256 hex digest of secret QR token',
  `qr_token` TEXT NULL DEFAULT NULL COMMENT 'App-key encrypted QR secret for authenticated ticket retrieval',
  `seat_labels` VARCHAR(255) NOT NULL COMMENT 'e.g. D5, D6',
  `status` ENUM('ACTIVE', 'USED', 'VOID', 'EXPIRED') NOT NULL DEFAULT 'ACTIVE',
  `checked_in_at` DATETIME NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_tickets_code` (`ticket_code`),
  UNIQUE KEY `uq_tickets_booking` (`booking_id`),
  UNIQUE KEY `uq_tickets_token_hash` (`qr_hash`),
  KEY `idx_tickets_showtime_status` (`showtime_id`, `status`),
  KEY `idx_tickets_branch_status` (`branch_id`, `status`),
  CONSTRAINT `fk_tickets_booking`
    FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_tickets_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_tickets_showtime`
    FOREIGN KEY (`showtime_id`) REFERENCES `showtimes` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_tickets_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `ticket_scans` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `ticket_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `qr_hash` CHAR(64) NOT NULL,
  `scanned_by` BIGINT UNSIGNED NOT NULL,
  `branch_id` BIGINT UNSIGNED NOT NULL,
  `result` ENUM('SUCCESS', 'ALREADY_USED', 'INVALID', 'VOID', 'EXPIRED', 'UNPAID', 'WRONG_BRANCH', 'OUTSIDE_WINDOW') NOT NULL,
  `device_info` VARCHAR(255) NULL DEFAULT NULL,
  `scanned_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_ticket_scans_ticket` (`ticket_id`),
  KEY `idx_ticket_scans_branch_time` (`branch_id`, `scanned_at`),
  CONSTRAINT `fk_ticket_scans_ticket`
    FOREIGN KEY (`ticket_id`) REFERENCES `tickets` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_ticket_scans_staff`
    FOREIGN KEY (`scanned_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_ticket_scans_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- 10. SYSTEM MODULE (Notifications, Audit Logs, Settings)
-- ============================================================================

CREATE TABLE IF NOT EXISTS `notifications` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `type` VARCHAR(64) NOT NULL,
  `title` VARCHAR(150) NOT NULL,
  `body` TEXT NOT NULL,
  `data` JSON NULL DEFAULT NULL,
  `channel` ENUM('IN_APP', 'FCM', 'EMAIL') NOT NULL DEFAULT 'IN_APP',
  `read_at` TIMESTAMP NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_notifications_user_read` (`user_id`, `read_at`, `created_at`),
  CONSTRAINT `fk_notifications_user`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `audit_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `branch_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `action` VARCHAR(100) NOT NULL,
  `target_type` VARCHAR(100) NOT NULL,
  `target_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `old_values` JSON NULL DEFAULT NULL,
  `new_values` JSON NULL DEFAULT NULL,
  `ip_address` VARCHAR(45) NULL DEFAULT NULL,
  `user_agent` VARCHAR(512) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_audit_logs_entity` (`target_type`, `target_id`),
  KEY `idx_audit_logs_actor_time` (`user_id`, `created_at`),
  KEY `idx_audit_logs_branch_time` (`branch_id`, `created_at`),
  CONSTRAINT `fk_audit_logs_actor`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_audit_logs_branch`
    FOREIGN KEY (`branch_id`) REFERENCES `cinema_branches` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `settings` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `key` VARCHAR(100) NOT NULL,
  `value` TEXT NOT NULL,
  `type` ENUM('STRING', 'INT', 'DECIMAL', 'BOOL', 'JSON') NOT NULL DEFAULT 'STRING',
  `description` VARCHAR(255) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_settings_key` (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================================
-- 11. BASELINE SEED DATA (Roles, Permissions, Brand, Operational Settings)
-- ============================================================================

INSERT INTO `roles` (`slug`, `name`, `description`, `is_branch_only`) VALUES
  ('customer', 'Customer', 'Browse movies, hold/book seats, pay via KHQR, view QR tickets', 0),
  ('super_admin', 'Super Admin', 'Full system administration across all cinema branches', 0),
  ('cinema_admin', 'Cinema Admin', 'Manage assigned cinema branch, theaters, showtimes, staff, and reports', 1),
  ('movie_manager', 'Movie Manager', 'Manage global movie catalog, genres, trailers, and release statuses', 0),
  ('booking_manager', 'Booking Manager', 'Monitor and manage customer bookings and seat holds', 1),
  ('cashier', 'Cashier', 'Review payment transactions, verify reconciliations, process refunds', 1),
  ('ticket_staff', 'Ticket Staff', 'Scan and validate customer QR tickets at cinema check-in', 1)
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`), `description` = VALUES(`description`);

INSERT INTO `permissions` (`slug`, `module`, `description`) VALUES
  ('movies.view', 'Movies', 'View movies and genres'),
  ('movies.manage', 'Movies', 'Create, edit, and archive movies and genres'),
  ('branches.view', 'Cinemas', 'View cinema branches'),
  ('branches.manage', 'Cinemas', 'Create and manage cinema branches'),
  ('theaters.manage', 'Theaters', 'Manage theaters and seat layout grids'),
  ('seats.block', 'Seats', 'Block or unblock seats for showtimes'),
  ('showtimes.view', 'Showtimes', 'View movie showtimes and seat availability'),
  ('showtimes.manage', 'Showtimes', 'Create, update, and cancel showtimes'),
  ('bookings.create', 'Bookings', 'Hold seats and create customer bookings'),
  ('bookings.view_own', 'Bookings', 'View own bookings and seat holds'),
  ('bookings.manage', 'Bookings', 'View and manage customer bookings'),
  ('payments.initiate', 'Payments', 'Initiate payment charges for own bookings'),
  ('payments.view', 'Payments', 'View payment records and webhooks'),
  ('payments.reconcile', 'Payments', 'Verify or reconcile pending payments'),
  ('payments.refund', 'Payments', 'Refund confirmed payments with mandatory audit log'),
  ('tickets.view_own', 'Tickets', 'View own issued QR tickets'),
  ('tickets.validate', 'Tickets', 'Scan and validate QR tickets at branch check-in'),
  ('promotions.manage', 'Promotions', 'Create and manage promotional discount codes'),
  ('staff.manage', 'Users', 'Create and manage staff accounts and role assignments'),
  ('reports.view', 'Reports', 'View sales, occupancy, and revenue reports'),
  ('audit_logs.view', 'System', 'View security and financial audit logs'),
  ('settings.manage', 'System', 'Modify global system settings')
ON DUPLICATE KEY UPDATE `description` = VALUES(`description`);

INSERT INTO `cinemas` (`code`, `name`, `tagline`, `support_email`, `support_phone`) VALUES
  ('CINEFLOW', 'CINEFLOW Cinema', 'Next-Generation Cinema Experience', 'support@cineflow.example.com', '+855 23 000 000')
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`);

INSERT INTO `settings` (`key`, `value`, `type`, `description`) VALUES
  ('seat_hold_ttl_seconds', '300', 'INT', 'Temporary seat hold duration in seconds (default 5 minutes)'),
  ('max_seats_per_booking', '8', 'INT', 'Maximum number of seats a customer can hold/book in one order'),
  ('usd_to_khr_rate', '4100', 'DECIMAL', 'Conversion rate from 1 USD to KHR for KHQR checkout'),
  ('khr_rounding_unit', '100', 'INT', 'Round KHR totals to nearest multiple (e.g. 100 KHR)'),
  ('checkin_open_minutes_before', '60', 'INT', 'Minutes before showtime start when QR check-in opens'),
  ('booking_cutoff_minutes', '0', 'INT', 'Minutes before showtime start after which customer bookings close'),
  ('display_timezone', 'Asia/Phnom_Penh', 'STRING', 'Default client presentation timezone')
ON DUPLICATE KEY UPDATE `description` = VALUES(`description`);

-- Wire default role -> permission mappings matching SRS Section 2.2
INSERT IGNORE INTO `permission_role` (`role_id`, `permission_id`)
SELECT r.id, p.id FROM `roles` r JOIN `permissions` p
WHERE (r.slug = 'super_admin')
   OR (r.slug = 'customer' AND p.slug IN (
        'movies.view', 'branches.view', 'showtimes.view',
        'bookings.create', 'bookings.view_own', 'payments.initiate', 'tickets.view_own'
      ))
   OR (r.slug = 'cinema_admin' AND p.slug IN (
        'movies.view', 'branches.view', 'branches.manage', 'theaters.manage',
        'seats.block', 'showtimes.view', 'showtimes.manage', 'bookings.manage',
        'payments.view', 'payments.reconcile', 'payments.refund', 'tickets.validate',
        'promotions.manage', 'staff.manage', 'reports.view', 'audit_logs.view'
      ))
   OR (r.slug = 'movie_manager' AND p.slug IN (
        'movies.view', 'movies.manage', 'branches.view', 'showtimes.view'
      ))
   OR (r.slug = 'booking_manager' AND p.slug IN (
        'movies.view', 'branches.view', 'seats.block', 'showtimes.view',
        'bookings.manage', 'payments.view', 'reports.view'
      ))
   OR (r.slug = 'cashier' AND p.slug IN (
        'movies.view', 'branches.view', 'showtimes.view',
        'payments.view', 'payments.reconcile', 'payments.refund', 'reports.view'
      ))
   OR (r.slug = 'ticket_staff' AND p.slug IN (
        'movies.view', 'branches.view', 'showtimes.view', 'tickets.validate'
      ));
