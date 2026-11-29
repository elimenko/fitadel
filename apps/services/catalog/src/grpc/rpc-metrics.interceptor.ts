import { type ServerUnaryCall, status } from '@grpc/grpc-js';
import {
  type CallHandler,
  type ExecutionContext,
  Injectable,
  type NestInterceptor,
} from '@nestjs/common';
import { RpcException } from '@nestjs/microservices';
import { metrics } from '@opentelemetry/api';
import { performance } from 'node:perf_hooks';
import { type Observable, tap } from 'rxjs';

/**
 * Records `rpc.server.call.duration` (OTel RPC conventions) for every gRPC call, with
 * the method and its status code by name: what the GetFood SLOs are computed from
 * (ADR-0013). The gRPC instrumentation records spans only, and an SLO should rest on a
 * metric we chose and keep stable anyway.
 *
 * A call is recorded once, at whichever comes first:
 * - the handler's answer or error;
 * - its deadline: grpc-js answers DEADLINE_EXCEEDED then, while the handler may still
 *   be waiting (on a database that stopped answering, say). Recorded only when the
 *   handler finishes, such a call would never count, and an outage would look like
 *   no traffic;
 * - the caller cancelling it: CANCELLED, or DEADLINE_EXCEEDED when that happens at the
 *   deadline. The caller's deadline runs out first (ours is the same plus the network
 *   time), so it usually cancels just before our timer fires.
 *
 * The buckets include 0.1 s, the latency SLO's threshold: a histogram can only say
 * how many calls were faster than one of its bucket boundaries.
 */
@Injectable()
export class RpcMetricsInterceptor implements NestInterceptor {
  private readonly duration = metrics
    .getMeter('catalog')
    .createHistogram('rpc.server.call.duration', {
      description: 'How long gRPC calls took, by method and status',
      unit: 's',
      advice: {
        explicitBucketBoundaries: [
          0.005, 0.01, 0.025, 0.05, 0.075, 0.1, 0.25, 0.5, 0.75, 1, 2.5, 5,
        ],
      },
    });

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    if (context.getType() !== 'rpc') return next.handle();
    // Nest passes grpc-js's call as the handler's third argument
    const call = context.getArgByIndex<ServerUnaryCall<unknown, unknown>>(2);
    // "/fitadel.catalog.v1.FoodService/GetFood", as the proto names it
    const method = call.getPath().replace(/^\//, '');
    const started = performance.now();

    let recorded = false;
    const record = (code: string) => {
      if (recorded) return;
      recorded = true;
      clearTimeout(deadlineTimer);
      call.off('cancelled', onCancelled);
      this.duration.record((performance.now() - started) / 1000, {
        'rpc.system.name': 'grpc',
        'rpc.method': method,
        'rpc.response.status_code': code,
      });
    };
    const deadline = Number(call.getDeadline());
    const deadlineTimer = Number.isFinite(deadline)
      ? setTimeout(
          () => record(status[status.DEADLINE_EXCEEDED]),
          Math.max(0, deadline - Date.now()),
        )
      : undefined;
    const onCancelled = () =>
      record(
        Date.now() >= deadline - DEADLINE_MARGIN_MS
          ? status[status.DEADLINE_EXCEEDED]
          : status[status.CANCELLED],
      );
    call.once('cancelled', onCancelled);

    return next.handle().pipe(
      tap({
        complete: () => record(status[status.OK]),
        error: (error: unknown) => record(statusOf(error)),
      }),
    );
  }
}

/** A cancel this close to the deadline is the caller's deadline running out */
const DEADLINE_MARGIN_MS = 100;

/** The gRPC status name a handler's error becomes; unknown errors are UNKNOWN */
function statusOf(error: unknown): string {
  const code =
    error instanceof RpcException
      ? (error.getError() as { code?: unknown }).code
      : undefined;
  return typeof code === 'number' && status[code]
    ? status[code]
    : status[status.UNKNOWN];
}
