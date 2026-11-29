-- Kafka headers for each event: the trace context of the request that recorded it
ALTER TABLE "outbox_event" ADD COLUMN "headers" JSONB;
