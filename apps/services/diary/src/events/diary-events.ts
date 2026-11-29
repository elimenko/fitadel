import { FOOD_LOGGED_TOPIC, FoodLogged } from '@fitadel/diary-events';
import { context, propagation, SpanKind, trace } from '@opentelemetry/api';
import type { Db } from '../prisma/prisma.service';
import { uuidv7 } from './uuidv7';

export interface LoggedFood {
  foodId: string;
  loggedAt: Date;
}

/**
 * Records the diary's events in the transaction of the change they announce, so the
 * change and its events commit together (ADR-0012). Entry code calls this and never
 * touches Kafka; whether events are on is decided once, by EVENTS_ENABLED.
 */
export abstract class DiaryEvents {
  /** Food entries were logged (new or copied): one FoodLogged each */
  abstract foodsLogged(db: Db, foods: LoggedFood[]): Promise<void>;
}

/**
 * Events on: each event is an outbox row, which the relay publishes.
 *
 * Each event gets a `create` span in the request's trace (OTel messaging conventions),
 * and that span's context is stored with the row (W3C `traceparent`). The relay sends
 * it along as Kafka headers, so the consumer's work joins this trace, however late it
 * happens (ADR-0013).
 */
export class OutboxEvents extends DiaryEvents {
  private readonly tracer = trace.getTracer('diary');

  async foodsLogged(db: Db, foods: LoggedFood[]): Promise<void> {
    if (foods.length === 0) return;
    await db.outboxEvent.createMany({
      data: foods.map(({ foodId, loggedAt }) => {
        const id = uuidv7(loggedAt.getTime());
        const event = { eventId: id, foodId, loggedAt };
        return {
          id,
          topic: FOOD_LOGGED_TOPIC,
          key: foodId,
          payload: new Uint8Array(FoodLogged.encode(event).finish()),
          headers: this.traceHeaders(id),
        };
      }),
    });
  }

  /** A `create` span for one event, and its context as headers (none untraced) */
  private traceHeaders(eventId: string): Record<string, string> | undefined {
    const span = this.tracer.startSpan(`create ${FOOD_LOGGED_TOPIC}`, {
      kind: SpanKind.PRODUCER,
      attributes: {
        'messaging.system': 'kafka',
        'messaging.operation.type': 'create',
        'messaging.operation.name': 'create',
        'messaging.destination.name': FOOD_LOGGED_TOPIC,
        'messaging.message.id': eventId,
      },
    });
    const headers: Record<string, string> = {};
    propagation.inject(trace.setSpan(context.active(), span), headers);
    span.end();
    return Object.keys(headers).length > 0 ? headers : undefined;
  }
}

/** Events off: nothing is recorded, so nothing piles up with no relay to send it */
export class NoEvents extends DiaryEvents {
  async foodsLogged(): Promise<void> {
    // Intentionally nothing
  }
}
