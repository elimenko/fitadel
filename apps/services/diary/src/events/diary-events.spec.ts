import { recordTelemetry } from '@fitadel/shared-telemetry/testing';
import { context, SpanKind, trace } from '@opentelemetry/api';
import type { Db } from '../prisma/prisma.service';
import { OutboxEvents } from './diary-events';

const telemetry = recordTelemetry();

/** A transaction that only remembers the outbox rows it was asked to insert */
function fakeDb() {
  const rows: { id: string; headers?: Record<string, string> }[] = [];
  const db = {
    outboxEvent: {
      createMany: async ({ data }: { data: typeof rows }) => {
        rows.push(...data);
        return { count: data.length };
      },
    },
  } as unknown as Db;
  return { db, rows };
}

const loggedFood = {
  foodId: '0195d6a8-7b7a-7cc1-9d8e-6f1a2b3c4d5e',
  loggedAt: new Date('2026-11-29T08:00:00Z'),
};

describe('OutboxEvents', () => {
  it("records a create span per event in the request's trace, and stores its context", async () => {
    const { db, rows } = fakeDb();
    const request = trace.getTracer('test').startSpan('POST /entries');
    await context.with(trace.setSpan(context.active(), request), () =>
      new OutboxEvents().foodsLogged(db, [loggedFood, loggedFood]),
    );
    request.end();

    const created = telemetry
      .spans()
      .filter((span) => span.name === 'create diary.food-logged');
    expect(created).toHaveLength(2);
    created.forEach((span, i) => {
      expect(span.kind).toBe(SpanKind.PRODUCER);
      expect(span.parentSpanContext?.spanId).toBe(request.spanContext().spanId);
      expect(span.attributes['messaging.message.id']).toBe(rows[i].id);
      // W3C traceparent: version-traceId-spanId-flags, pointing at the create span
      const { traceId, spanId } = span.spanContext();
      expect(rows[i].headers).toEqual({
        traceparent: `00-${traceId}-${spanId}-01`,
      });
    });
  });
});
