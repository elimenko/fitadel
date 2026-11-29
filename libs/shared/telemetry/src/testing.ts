/**
 * Telemetry recorded in memory, for tests of code that makes its own spans and metrics
 * (the OpenTelemetry API). Separate from the package's main entry, which starts the
 * real SDK. Auto-instrumentation (http, pg, gRPC) doesn't run under Jest: Jest loads
 * modules itself, so require() hooks never see them.
 *
 * Call recordTelemetry() before the code under test gets its meters: unlike tracers,
 * a meter taken before a provider is registered stays a no-op.
 */
import {
  context,
  metrics,
  propagation,
  trace,
  type HrTime,
} from '@opentelemetry/api';
import { AsyncLocalStorageContextManager } from '@opentelemetry/context-async-hooks';
import { W3CTraceContextPropagator } from '@opentelemetry/core';
import {
  type DataPoint,
  MeterProvider,
  MetricReader,
} from '@opentelemetry/sdk-metrics';
import {
  InMemorySpanExporter,
  type ReadableSpan,
  SimpleSpanProcessor,
  TracerProvider,
} from '@opentelemetry/sdk-trace';

/** Collects on demand, never on a timer */
class OnDemandReader extends MetricReader {
  protected override async onForceFlush(): Promise<void> {
    // Nothing buffered
  }
  protected override async onShutdown(): Promise<void> {
    // Nothing to release
  }
}

export interface RecordedTelemetry {
  /** Ended spans, oldest first */
  spans(): ReadableSpan[];
  /** The current data points of a metric, by name (none if it never recorded) */
  points<T = number>(name: string): Promise<DataPoint<T>[]>;
}

export function recordTelemetry(): RecordedTelemetry {
  const exporter = new InMemorySpanExporter();
  const reader = new OnDemandReader();
  context.setGlobalContextManager(
    new AsyncLocalStorageContextManager().enable(),
  );
  propagation.setGlobalPropagator(new W3CTraceContextPropagator());
  trace.setGlobalTracerProvider(
    new TracerProvider({
      spanProcessors: [new SimpleSpanProcessor({ exporter })],
    }),
  );
  metrics.setGlobalMeterProvider(new MeterProvider({ readers: [reader] }));

  return {
    spans: () => exporter.getFinishedSpans(),
    points: async <T>(name: string) => {
      const { resourceMetrics } = await reader.collect();
      return resourceMetrics.scopeMetrics
        .flatMap((scope) => scope.metrics)
        .filter((metric) => metric.descriptor.name === name)
        .flatMap((metric) => metric.dataPoints as DataPoint<T>[]);
    },
  };
}

/** Milliseconds since the epoch, from a span's start or end time */
export const millis = ([seconds, nanos]: HrTime) => seconds * 1e3 + nanos / 1e6;
