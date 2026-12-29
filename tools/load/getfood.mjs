#!/usr/bin/env node
// Steady GetFood traffic against the catalog's gRPC port, standing in for users so the
// SLO dashboard and its burn-rate alerts have something to measure (ADR-0013).
//
//   node tools/load/getfood.mjs [--rate 10] [--duration 600] [--missing 0.1]
//
// Food ids come from the catalog's public search, so no token is needed. A share of
// the calls (--missing) asks for ids that don't exist: NOT_FOUND, a client error, which
// doesn't spend the error budget.
import { credentials, loadPackageDefinition, status } from '@grpc/grpc-js';
import { loadSync } from '@grpc/proto-loader';
import { randomUUID } from 'node:crypto';
import { join } from 'node:path';
import { performance } from 'node:perf_hooks';
import { parseArgs } from 'node:util';

const { values: args } = parseArgs({
  options: {
    rate: { type: 'string', default: '10' }, // calls per second
    duration: { type: 'string', default: '600' }, // seconds
    missing: { type: 'string', default: '0.1' }, // share of unknown ids
    grpc: { type: 'string', default: 'localhost:50051' },
    catalog: { type: 'string', default: 'http://localhost:3000' },
  },
});
const rate = Number(args.rate);
const durationMs = Number(args.duration) * 1000;
const missing = Number(args.missing);
// The diary's deadline for the same call (ADR-0011)
const DEADLINE_MS = 1000;

/** Public foods to ask for, from a few common searches */
async function foodIds() {
  const ids = new Set();
  for (const q of ['mleko', 'ser', 'chleb', 'jogurt', 'oats']) {
    const response = await fetch(`${args.catalog}/v1/foods?q=${q}&limit=50`);
    if (!response.ok) throw new Error(`Search failed: ${response.status}`);
    for (const food of (await response.json()).items) ids.add(food.id);
  }
  if (ids.size === 0) throw new Error('The catalog has no foods to ask for');
  return [...ids];
}

const proto = join(
  import.meta.dirname,
  '../../libs/services/catalog-grpc/proto',
);
const { fitadel } = loadPackageDefinition(
  loadSync('fitadel/catalog/v1/food_service.proto', {
    includeDirs: [proto],
    keepCase: false,
    defaults: false,
  }),
);
const client = new fitadel.catalog.v1.FoodService(
  args.grpc,
  credentials.createInsecure(),
);

const ids = await foodIds();
const byStatus = new Map();
const durations = [];
const getFood = (id) =>
  new Promise((resolve) => {
    const started = performance.now();
    client.getFood(
      { id, languages: ['pl', 'en'] },
      { deadline: Date.now() + DEADLINE_MS },
      (error) => {
        durations.push(performance.now() - started);
        const code = status[error?.code ?? status.OK];
        byStatus.set(code, (byStatus.get(code) ?? 0) + 1);
        resolve();
      },
    );
  });

function report() {
  const sorted = durations.splice(0).sort((a, b) => a - b);
  const p95 = sorted[Math.floor(sorted.length * 0.95)] ?? 0;
  const counts = [...byStatus].map(([code, n]) => `${code} ${n}`).join(', ');
  console.log(
    `${counts || 'no calls yet'} so far | p95 ${p95.toFixed(0)} ms (last 10 s)`,
  );
}

console.log(
  `GetFood at ${rate}/s for ${durationMs / 1000} s, ${ids.length} foods, ` +
    `${missing * 100}% unknown ids → ${args.grpc}`,
);
const inFlight = new Set();
const fire = setInterval(() => {
  const id =
    Math.random() < missing
      ? randomUUID()
      : ids[Math.floor(Math.random() * ids.length)];
  const call = getFood(id).finally(() => inFlight.delete(call));
  inFlight.add(call);
}, 1000 / rate);
const reporter = setInterval(report, 10_000);

async function stop() {
  clearInterval(fire);
  clearInterval(reporter);
  await Promise.all(inFlight);
  report();
  client.close();
}
process.once('SIGINT', () => void stop());
setTimeout(() => void stop(), durationMs);
