import { Injectable } from '@nestjs/common';
import { Prisma, type Meal } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import type { Entry } from './day.dto';
import { toEntry } from './entry.service';

export const DEFAULT_RECENT_FOODS = 20;
export const MAX_RECENT_FOODS = 50;

export interface RecentFoodsQuery {
  /** Only entries in this meal */
  meal?: Meal;
  limit?: number;
}

/**
 * A user's recent foods: the latest entry of each distinct food, newest first. A catalog
 * food is the same food by its id; a manual entry by its exact name, and one without a
 * name isn't listed. Computed on read from diary_entry (uuidv7 ids sort by the time an
 * entry was logged), so deleting or editing entries needs nothing extra.
 */
@Injectable()
export class RecentFoodsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(
    userId: string,
    { meal, limit = DEFAULT_RECENT_FOODS }: RecentFoodsQuery = {},
  ): Promise<Entry[]> {
    // The CASE groups manual entries by name and food entries by id alone: a food
    // entry's name is the food's name when it was logged, which can change.
    // $queryRaw sends every ${...} as a bound parameter, never as SQL text.
    const latest = await this.prisma.$queryRaw<{ id: string }[]>`
      SELECT id FROM (
        SELECT DISTINCT ON (food_id, CASE WHEN food_id IS NULL THEN name END) id
        FROM diary_entry
        WHERE user_id = ${userId}::uuid
          AND (food_id IS NOT NULL OR name IS NOT NULL)
          ${meal ? Prisma.sql`AND meal = ${meal}::"meal"` : Prisma.empty}
        ORDER BY food_id, CASE WHEN food_id IS NULL THEN name END, id DESC
      ) latest
      ORDER BY id DESC
      LIMIT ${limit}
    `;
    if (latest.length === 0) return [];

    const ids = latest.map((row) => row.id);
    const rows = await this.prisma.diaryEntry.findMany({
      where: { userId, id: { in: ids } },
    });
    const order = new Map(ids.map((id, index) => [id, index]));
    return rows
      .sort((a, b) => (order.get(a.id) ?? 0) - (order.get(b.id) ?? 0))
      .map(toEntry);
  }
}
