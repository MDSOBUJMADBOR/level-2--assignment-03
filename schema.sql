

-- =========================================
-- EVENT TICKET BOOKING SYSTEM
-- Database Schema
-- PostgreSQL
-- =========================================

CREATE DATABASE event_booking;



-- =========================================
-- 1. USERS TABLE
-- =========================================

CREATE TABLE users (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    name VARCHAR(100) NOT NULL,

    email VARCHAR(150) NOT NULL UNIQUE,

    password TEXT NOT NULL,

    role VARCHAR(20) NOT NULL DEFAULT 'attendee'
        CHECK (role IN ('attendee', 'organizer')),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);


-- =========================================
-- 2. EVENTS TABLE
-- =========================================

CREATE TABLE events (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    title VARCHAR(200) NOT NULL,

    description TEXT NOT NULL,

    category VARCHAR(100) NOT NULL,

    date TIMESTAMP NOT NULL,

    location VARCHAR(255) NOT NULL,

    total_seats INT NOT NULL CHECK (total_seats > 0),

    available_seats INT NOT NULL,

    price NUMERIC(10, 2) NOT NULL CHECK (price >= 0),

    organizer_id INT NOT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT fk_event_organizer
        FOREIGN KEY (organizer_id)
        REFERENCES users(id),

    CONSTRAINT check_available_seats
        CHECK (
            available_seats >= 0
            AND available_seats <= total_seats
        ),

    CONSTRAINT check_initial_seats
        CHECK (available_seats = total_seats)
);


-- =========================================
-- 3. BOOKINGS TABLE
-- =========================================

CREATE TABLE bookings (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    event_id INT NOT NULL,

    attendee_id INT NOT NULL,

    tickets_booked INT NOT NULL CHECK (tickets_booked >= 1),

    total_price NUMERIC(10, 2) NOT NULL CHECK (total_price >= 0),

    status VARCHAR(20) NOT NULL DEFAULT 'confirmed'
        CHECK (status IN ('confirmed', 'cancelled')),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT fk_booking_event
        FOREIGN KEY (event_id)
        REFERENCES events(id),

    CONSTRAINT fk_booking_attendee
        FOREIGN KEY (attendee_id)
        REFERENCES users(id)
);





-- =========================================
-- 4. AUTOMATIC UPDATED_AT TRIGGER FUNCTION
-- =========================================

CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


-- =========================================
-- 5. APPLY UPDATED_AT TRIGGERS
-- =========================================

CREATE TRIGGER update_users_timestamp
BEFORE UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();


CREATE TRIGGER update_events_timestamp
BEFORE UPDATE ON events
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();


CREATE TRIGGER update_bookings_timestamp
BEFORE UPDATE ON bookings
FOR EACH ROW
EXECUTE FUNCTION update_updated_at();


-- =========================================
-- 6. BOOKING AND SEAT MANAGEMENT
-- =========================================

CREATE OR REPLACE FUNCTION manage_booking_seats()
RETURNS TRIGGER AS $$
DECLARE
    event_price NUMERIC(10, 2);
BEGIN

    -- New booking
    IF TG_OP = 'INSERT' THEN

        -- Prevent organizer from booking own event
        IF EXISTS (
            SELECT 1
            FROM events e
            JOIN users u ON u.id = NEW.attendee_id
            WHERE e.id = NEW.event_id
              AND u.role = 'organizer'
              AND e.organizer_id = NEW.attendee_id
        ) THEN
            RAISE EXCEPTION
                'Organizer cannot book their own event';
        END IF;

        -- Lock event row and check available seats
        SELECT price
        INTO event_price
        FROM events
        WHERE id = NEW.event_id
          AND available_seats >= NEW.tickets_booked
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Event not found or insufficient available seats';
        END IF;

        -- Set booking total based on current ticket price
        NEW.total_price := NEW.tickets_booked * event_price;

        NEW.status := 'confirmed';

        -- Reduce available seats
        UPDATE events
        SET available_seats =
            available_seats - NEW.tickets_booked
        WHERE id = NEW.event_id;

        RETURN NEW;

    -- Cancel booking
    ELSIF TG_OP = 'UPDATE' THEN

        IF OLD.status = 'confirmed'
           AND NEW.status = 'cancelled' THEN

            UPDATE events
            SET available_seats =
                available_seats + OLD.tickets_booked
            WHERE id = OLD.event_id;

        ELSIF OLD.status = 'cancelled'
           AND NEW.status = 'confirmed' THEN

            RAISE EXCEPTION
                'Cancelled bookings cannot be re-confirmed';

        END IF;

        -- Booking details cannot be changed after creation
        IF NEW.event_id <> OLD.event_id
           OR NEW.attendee_id <> OLD.attendee_id
           OR NEW.tickets_booked <> OLD.tickets_booked
           OR NEW.total_price <> OLD.total_price THEN

            RAISE EXCEPTION
                'Booking details cannot be changed';
        END IF;

        RETURN NEW;

    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER booking_seat_management
BEFORE INSERT OR UPDATE ON bookings
FOR EACH ROW
EXECUTE FUNCTION manage_booking_seats();

