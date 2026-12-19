CREATE TABLE "users"(
    "id" SERIAL NOT NULL,
    "name" VARCHAR(100) NOT NULL,
    "email" VARCHAR(150) NOT NULL,
    "password" TEXT NOT NULL,
    "role" VARCHAR(255) CHECK
        ("role" IN('attendee', 'organizer')) NOT NULL DEFAULT 'attendee',
        "created_at" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
        "updated_at" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);
ALTER TABLE
    "users" ADD PRIMARY KEY("id");
ALTER TABLE
    "users" ADD CONSTRAINT "users_email_unique" UNIQUE("email");
CREATE TABLE "events"(
    "id" SERIAL NOT NULL,
    "title" VARCHAR(200) NOT NULL,
    "description" TEXT NOT NULL,
    "category" VARCHAR(100) NOT NULL,
    "date" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL,
    "location" VARCHAR(255) NOT NULL,
    "total_seats" INTEGER NOT NULL,
    "available_seats" INTEGER NOT NULL,
    "price" DECIMAL(10, 2) NOT NULL,
    "organizer_id" INTEGER NOT NULL,
    "created_at" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);
ALTER TABLE
    "events" ADD PRIMARY KEY("id");
CREATE TABLE "bookings"(
    "id" SERIAL NOT NULL,
    "event_id" INTEGER NOT NULL,
    "attendee_id" INTEGER NOT NULL,
    "tickets_booked" INTEGER NOT NULL,
    "total_price" DECIMAL(10, 2) NOT NULL,
    "status" VARCHAR(255) CHECK
        (
            "status" IN('confirmed', 'cancelled')
        ) NOT NULL DEFAULT 'confirmed',
        "created_at" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
        "updated_at" TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);
ALTER TABLE
    "bookings" ADD PRIMARY KEY("id");
ALTER TABLE
    "bookings" ADD CONSTRAINT "bookings_id_foreign" FOREIGN KEY("id") REFERENCES "events"("title");
ALTER TABLE
    "bookings" ADD CONSTRAINT "bookings_id_foreign" FOREIGN KEY("id") REFERENCES "users"("name");
ALTER TABLE
    "events" ADD CONSTRAINT "events_id_foreign" FOREIGN KEY("id") REFERENCES "users"("id");