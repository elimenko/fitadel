import { Injectable } from '@nestjs/common';
import { Prisma, type Meal } from '../generated/prisma/client';
import { fromDbDate } from '../calendar-date';
import { PrismaService } from '../prisma/prisma.service';
import { DEFAULT_RECENT_FOODS, type Entry } from './day.dto';
import { toEntry } from './entry.service';

/** The window counts the days ending on the requested date, both ends included */
export const FREQUENT_FOODS_WINDOW_DAYS = 90;
/** A food logged on fewer days in the window isn't listed */
export const FREQUENT_FOODS_MIN_DAYS = 2;

export interface FrequentFoodsQuery {
  /** The window's last day, a calendar date (YYYY-MM-DD) */
  date: string;
  /** Count only entries in this meal */
  meal?: Meal;
  limit?: number;
}

export interface FrequentFood {
  /** The food's latest entry in the window: latest date, then the one logged last */
  entry: Entry;
  /** Distinct diary dates the food was logged on in the window */
  days: number;
  /** The latest of those dates */
  lastLoggedOn: string;
}

/**
 * A user's frequent foods: the distinct foods they logged on the most days within the
 * window, most days first, then the latest date, then the entry logged last. Foods are
 * grouped as in recent foods: a catalog food by its id, a manual entry by its exact
 * name, and one without a name isn't counted. Computed on read; the (user_id, date)
 * index bounds it to the window.
 */
@Injectable()
export class FrequentFoodsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(
    userId: string,
    { date, meal, limit = DEFAULT_RECENT_FOODS }: FrequentFoodsQuery,
  ): Promise<FrequentFood[]> {
    // count(DISTINCT date): more entries of a food on one date, in any meals, count it
    // once. array_agg(...)[1] is the entry with the latest date, then the latest id
    // (uuidv7: logged last). $queryRaw sends every ${...} as a bound parameter.
    const ranked = await this.prisma.$queryRaw<
      { entry_id: string; days: number; last_on: Date }[]
    >`
      SELECT (array_agg(id ORDER BY date DESC, id DESC))[1] AS entry_id,
             count(DISTINCT date)::int AS days,
             max(date) AS last_on
      FROM diary_entry
      WHERE user_id = ${userId}::uuid
        AND date BETWEEN ${date}::date - ${FREQUENT_FOODS_WINDOW_DAYS - 1}::int
                     AND ${date}::date
        AND (food_id IS NOT NULL OR name IS NOT NULL)
        ${meal ? Prisma.sql`AND meal = ${meal}::"meal"` : Prisma.empty}
      GROUP BY food_id, CASE WHEN food_id IS NULL THEN name END
      HAVING count(DISTINCT date) >= ${FREQUENT_FOODS_MIN_DAYS}
      ORDER BY days DESC, last_on DESC, entry_id DESC
      LIMIT ${limit}
    `;
    if (ranked.length === 0) return [];

    const rows = await this.prisma.diaryEntry.findMany({
      where: { userId, id: { in: ranked.map((row) => row.entry_id) } },
    });
    const entries = new Map(rows.map((row) => [row.id, toEntry(row)]));
    return ranked.flatMap(({ entry_id, days, last_on }) => {
      const entry = entries.get(entry_id);
      // Gone only if deleted between the two queries
      return entry ? [{ entry, days, lastLoggedOn: fromDbDate(last_on) }] : [];
    });
  }
}
